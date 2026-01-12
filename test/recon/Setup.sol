// SPDX-License-Identifier: GPL-2.0
pragma solidity ^0.8.0;

// Chimera deps
import {BaseSetup} from "@chimera/BaseSetup.sol";
import {vm} from "@chimera/Hevm.sol";

// Managers
import {ActorManager} from "@recon/ActorManager.sol";
import {AssetManager} from "@recon/AssetManager.sol";

// Helpers
import {Utils} from "@recon/Utils.sol";

// Your deps
import "src/RewardsManager.sol";

/// @dev MockVault contract that wraps notifyTransfer calls so msg.sender is the vault address
/// @notice This simulates real vault integrations where vaults report balance changes
contract MockVault {
    RewardsManager public rewardsManager;

    constructor(RewardsManager _rewardsManager) {
        rewardsManager = _rewardsManager;
    }

    /// @dev Simulate a deposit - from is address(0), to is the user
    function deposit(address user, uint256 amount) external {
        rewardsManager.notifyTransfer(address(0), user, amount);
    }

    /// @dev Simulate a withdrawal - to is address(0), from is the user
    function withdraw(address user, uint256 amount) external {
        rewardsManager.notifyTransfer(user, address(0), amount);
    }

    /// @dev Simulate a transfer between users
    function transfer(address from, address to, uint256 amount) external {
        rewardsManager.notifyTransfer(from, to, amount);
    }
}

abstract contract Setup is BaseSetup, ActorManager, AssetManager, Utils {
    // === ARCHITECTURE NOTES === //
    // @audit ARCHITECTURE: RewardsManager is a passive singleton - it doesn't deploy vaults, it just tracks balances when vaults call notifyTransfer. This means we need MockVault contracts that act as the msg.sender.
    // @audit CHOSE moderate complexity because: (1) single RewardsManager makes sense architecturally, (2) multiple vaults provide meaningful state exploration, (3) time manipulation is critical for epoch-based logic.
    // @audit NOT TESTING: Fee-on-transfer tokens - would require custom mock and addBulkRewards explicitly rejects them. Only addReward supports fee-on-transfer. Keeping token simple for initial coverage.
    // @audit NOT TESTING: Self-emitting vaults (where vault address == reward token) - these use claimRewardEmitting/tear functions. Would require vault that is also an ERC20. Deferred for complexity.
    // @audit NOT TESTING: Very long epoch chains (100+ epochs) - gas limits would make these tests impractical. Testing up to ~10-20 epochs should cover logic correctness.
    // @audit UNCERTAINTY: Whether MockVault needs to implement IERC20 interface for self-emitting tests. Current decision is NO - keeping MockVault simple as just a notifyTransfer wrapper.
    // @audit ASSUMPTION: Standard ERC20 (from AssetManager) is sufficient for reward tokens. No special token behaviors needed beyond transfer/approve.
    // @audit ASSUMPTION: Two actors (address(this) + 1 additional) is sufficient. Three-party scenarios are rare in this contract - most interactions are user <-> vault <-> rewards.
    // @audit TIME SENSITIVITY: This is the most critical aspect. DEPLOY_TIME is immutable and epochs calculate from it. Must use vm.warp() to progress through epochs for meaningful tests.
    // @audit STRUCT PARAMS: OptimizedClaimParams contains address[] tokens which is hard to fuzz. Using single stored struct with helper functions to modify it incrementally.

    // === Constants === //
    uint256 internal constant DECIMALS = 18;
    uint256 internal constant SECONDS_PER_EPOCH = 604800; // 1 week in seconds

    // === Core Contracts === //
    RewardsManager rewardsManager;

    // === Multi-instance contract arrays === //
    // @audit Multiple vaults allow testing cross-vault interactions, different reward distributions, and vault-specific edge cases. Vaults are identified by msg.sender in notifyTransfer calls.
    MockVault[] internal deployedVaults;

    // === Struct Parameters === //
    // @audit OptimizedClaimParams is passed to reap() and tear() functions. Fuzzer struggles with struct params containing dynamic arrays (tokens[]). Store a single config and update it via helper functions.
    RewardsManager.OptimizedClaimParams internal optimizedClaimParams;

    /// === Setup === ///
    /// This contains all calls to be performed in the tester constructor, both for Echidna and Foundry
    function setup() internal virtual override {
        // 1. Time warp - essential for epoch-based testing
        // @audit RewardsManager is heavily time-dependent. Epochs are 604800 seconds (1 week). Points accrue as balance * time.
        vm.warp(block.timestamp + 1);

        // 2. Deploy the RewardsManager singleton
        // @audit RewardsManager is a singleton accounting system - only one instance makes sense. Multiple instances would not interact.
        rewardsManager = new RewardsManager();

        // 3. Add additional actor for multi-user testing
        // @audit Need 2 actors total (address(this) + 1) to test: (1) transfers between users via notifyTransfer, (2) competing users claiming from same reward pool, (3) different users with different point accruals.
        _addActor(address(0x10000));

        // 4. Deploy reward token using AssetManager
        // @audit Standard ERC20 is sufficient for reward distribution. Using AssetManager allows fuzzer to switch between multiple reward tokens.
        _newAsset(uint8(DECIMALS));

        // 5. Deploy initial MockVault instance
        // @audit Need at least one vault to start testing. Additional vaults can be deployed via helper function.
        MockVault initialVault = new MockVault(rewardsManager);
        deployedVaults.push(initialVault);

        // 6. Initialize the OptimizedClaimParams struct with default values
        // @audit Initialize with safe defaults - epoch 1, first vault, empty tokens array
        address[] memory emptyTokens = new address[](0);
        optimizedClaimParams = RewardsManager.OptimizedClaimParams({
            epochStart: 1,
            epochEnd: 1,
            vault: address(initialVault),
            tokens: emptyTokens
        });

        // 7. Set up approvals array - rewardsManager needs to pull tokens for addReward calls
        // @audit addReward uses safeTransferFrom - actors need to approve rewardsManager to add rewards
        address[] memory approvalArray = new address[](1);
        approvalArray[0] = address(rewardsManager);

        // 8. Finalize - mint tokens to actors and set approvals
        // @audit Actors need token balances to add rewards via addReward functions
        _finalizeAssetDeployment(_getActors(), approvalArray, type(uint88).max);
    }

    // === Dynamic Deploy Helpers === //

    /// @dev Deploy a new MockVault instance and add to the deployedVaults array
    // @audit Lets fuzzer control when and how many vaults exist
    function helper_deployVault() public {
        MockVault newVault = new MockVault(rewardsManager);
        deployedVaults.push(newVault);
    }

    // === Time Helper Functions === //

    /// @dev Warp time forward by one full epoch (SECONDS_PER_EPOCH)
    // @audit Essential for testing epoch transitions and claim eligibility
    function helper_warpToNextEpoch() public {
        vm.warp(block.timestamp + SECONDS_PER_EPOCH);
    }

    /// @dev Warp time forward by a bounded amount
    /// @param secondsToWarp Number of seconds to warp forward (capped at 10 epochs max for safety)
    // @audit Allows testing partial epoch accruals and time-weighted point calculations
    function helper_warpForward(uint256 secondsToWarp) public {
        // Cap at 10 epochs to avoid gas issues with very long epoch chains
        uint256 maxWarp = SECONDS_PER_EPOCH * 10;
        uint256 boundedWarp = secondsToWarp % maxWarp;
        if (boundedWarp == 0) boundedWarp = 1; // At least warp 1 second
        vm.warp(block.timestamp + boundedWarp);
    }

    // === Struct Helper Functions === //

    /// @dev Update the stored OptimizedClaimParams with new epoch range and vault
    /// @param epochStart Start epoch for claiming
    /// @param epochEnd End epoch for claiming
    /// @param vaultIndex Index into deployedVaults array (will be modulo'd for safety)
    // @audit Allows fuzzer to configure claim params without struggling with struct generation
    function helper_updateClaimParams(uint256 epochStart, uint256 epochEnd, uint8 vaultIndex) public {
        // Ensure valid epoch ordering
        if (epochEnd < epochStart) {
            epochEnd = epochStart;
        }
        
        // Bound epoch values to reasonable range
        uint256 current = rewardsManager.currentEpoch();
        if (epochStart < 1) epochStart = 1;
        if (epochEnd >= current) epochEnd = current > 1 ? current - 1 : 1;
        if (epochStart > epochEnd) epochStart = epochEnd;

        optimizedClaimParams.epochStart = epochStart;
        optimizedClaimParams.epochEnd = epochEnd;
        optimizedClaimParams.vault = address(_getDeployedVault(vaultIndex));
    }

    /// @dev Add a token to the tokens array in OptimizedClaimParams
    /// @param token Address of the token to add
    // @audit Dynamic arrays in structs are hard to fuzz - build incrementally
    function helper_addTokenToClaimParams(address token) public {
        // Check for duplicates before adding
        for (uint256 i = 0; i < optimizedClaimParams.tokens.length; i++) {
            if (optimizedClaimParams.tokens[i] == token) {
                return; // Already exists, don't add duplicate
            }
        }
        
        // Create new array with one more slot
        address[] memory newTokens = new address[](optimizedClaimParams.tokens.length + 1);
        for (uint256 i = 0; i < optimizedClaimParams.tokens.length; i++) {
            newTokens[i] = optimizedClaimParams.tokens[i];
        }
        newTokens[optimizedClaimParams.tokens.length] = token;
        optimizedClaimParams.tokens = newTokens;
    }

    /// @dev Clear the tokens array in OptimizedClaimParams
    // @audit Allows resetting the claim params tokens for new claim scenarios
    function helper_clearClaimParamsTokens() public {
        optimizedClaimParams.tokens = new address[](0);
    }

    // === Instance Getters === //

    /// @dev Get a vault from the deployedVaults array using modulo for safe indexing
    /// @param index Index to use (will be modulo'd by array length)
    /// @return MockVault instance at the computed index
    // @audit Allows fuzzer to select different vaults via bounded index
    function _getDeployedVault(uint8 index) internal view returns (MockVault) {
        return deployedVaults[index % deployedVaults.length];
    }

    /// @dev Get the number of deployed vaults
    /// @return Number of vaults in the deployedVaults array
    function _getDeployedVaultsCount() internal view returns (uint256) {
        return deployedVaults.length;
    }

    /// @dev Get the stored OptimizedClaimParams
    /// @return The current optimizedClaimParams struct
    function _getOptimizedClaimParams() internal view returns (RewardsManager.OptimizedClaimParams memory) {
        return optimizedClaimParams;
    }

    // === MODIFIERS === //
    // Prank admin and actor
    
    modifier asAdmin {
        vm.prank(address(this));
        _;
    }

    modifier asActor {
        vm.prank(address(_getActor()));
        _;
    }
}
