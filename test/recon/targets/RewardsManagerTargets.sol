// SPDX-License-Identifier: GPL-2.0
pragma solidity ^0.8.0;

import {BaseTargetFunctions} from "@chimera/BaseTargetFunctions.sol";
import {BeforeAfter} from "../BeforeAfter.sol";
import {Properties} from "../Properties.sol";
// Chimera deps
import {vm} from "@chimera/Hevm.sol";

// Helpers
import {Panic} from "@recon/Panic.sol";

import {MockERC20} from "@recon/MockERC20.sol";
import "src/RewardsManager.sol";
import {MockVault} from "../Setup.sol";

abstract contract RewardsManagerTargets is
    BaseTargetFunctions,
    Properties
{
    /// CUSTOM TARGET FUNCTIONS - Add your own target functions here ///

    // === CLAMPED HANDLERS === //

    /// @dev Clamped handler for accrueUser - clamps epochId to current epoch
    function rewardsManager_accrueUser_clamped(uint256 epochId, uint8 vaultIndex, uint8 userEntropy) public {
        // Clamp epochId to be within valid range (1 to currentEpoch)
        uint256 currentEpochId = rewardsManager.currentEpoch();
        if (currentEpochId == 0) currentEpochId = 1;
        epochId = (epochId % currentEpochId) + 1;
        
        // Select vault from deployed vaults
        address vault = address(_getDeployedVault(vaultIndex));
        
        // Select user from actors
        address[] memory actors = _getActors();
        address user = actors[userEntropy % actors.length];
        
        rewardsManager_accrueUser(epochId, vault, user);
    }

    /// @dev Clamped handler for accrueVault - clamps epochId to current epoch
    function rewardsManager_accrueVault_clamped(uint256 epochId, uint8 vaultIndex) public {
        // Clamp epochId to be within valid range (1 to currentEpoch)
        uint256 currentEpochId = rewardsManager.currentEpoch();
        if (currentEpochId == 0) currentEpochId = 1;
        epochId = (epochId % currentEpochId) + 1;
        
        // Select vault from deployed vaults
        address vault = address(_getDeployedVault(vaultIndex));
        
        rewardsManager_accrueVault(epochId, vault);
    }

    /// @dev Clamped handler for addReward - clamps amount to actor balance, epochId to future epochs
    function rewardsManager_addReward_clamped(uint256 epochId, uint8 vaultIndex, uint256 amount) public {
        // Clamp epochId to current or future epoch
        uint256 currentEpochId = rewardsManager.currentEpoch();
        epochId = currentEpochId + (epochId % 10); // Allow up to 10 epochs in the future
        
        // Select vault from deployed vaults
        address vault = address(_getDeployedVault(vaultIndex));
        
        // Get the current asset (reward token)
        address token = _getAsset();
        
        // Clamp amount to actor's balance (+ 1 to allow max value)
        uint256 actorBalance = MockERC20(token).balanceOf(_getActor());
        if (actorBalance > 0) {
            amount = amount % (actorBalance + 1);
        } else {
            amount = 0;
        }
        
        // Ensure approval is set for rewardsManager
        vm.prank(_getActor());
        MockERC20(token).approve(address(rewardsManager), amount);
        
        rewardsManager_addReward(epochId, vault, token, amount);
    }

    /// @dev Clamped handler for addBulkRewardsLinearly - clamps total to actor balance
    function rewardsManager_addBulkRewardsLinearly_clamped(uint256 epochStart, uint256 epochEnd, uint8 vaultIndex, uint256 total) public {
        // Clamp epochStart to current or future epoch
        uint256 currentEpochId = rewardsManager.currentEpoch();
        epochStart = currentEpochId + (epochStart % 5); // Start within 5 epochs from now
        
        // Clamp epochEnd to be >= epochStart and within reasonable range
        epochEnd = epochStart + (epochEnd % 5) + 1; // At least 1 epoch, up to 5 more
        
        // Select vault from deployed vaults
        address vault = address(_getDeployedVault(vaultIndex));
        
        // Get the current asset (reward token)
        address token = _getAsset();
        
        // Clamp total to actor's balance (+ 1 to allow max value)
        uint256 actorBalance = MockERC20(token).balanceOf(_getActor());
        uint256 totalEpochs = epochEnd - epochStart + 1;
        
        if (actorBalance > 0) {
            total = total % (actorBalance + 1);
        } else {
            total = 0;
        }
        
        // Ensure total is divisible by totalEpochs (requirement of the function)
        total = (total / totalEpochs) * totalEpochs;
        
        // Ensure approval is set for rewardsManager
        vm.prank(_getActor());
        MockERC20(token).approve(address(rewardsManager), total);
        
        rewardsManager_addBulkRewardsLinearly(epochStart, epochEnd, vault, token, total);
    }

    /// @dev Clamped handler for addBulkRewards - creates a simple amounts array
    function rewardsManager_addBulkRewards_clamped(uint256 epochStart, uint256 numEpochs, uint8 vaultIndex, uint256 amountPerEpoch) public {
        // Clamp epochStart to current or future epoch
        uint256 currentEpochId = rewardsManager.currentEpoch();
        epochStart = currentEpochId + (epochStart % 5);
        
        // Clamp numEpochs to reasonable range (1-5)
        numEpochs = (numEpochs % 5) + 1;
        uint256 epochEnd = epochStart + numEpochs - 1;
        
        // Select vault from deployed vaults
        address vault = address(_getDeployedVault(vaultIndex));
        
        // Get the current asset (reward token)
        address token = _getAsset();
        
        // Clamp amountPerEpoch based on actor balance
        uint256 actorBalance = MockERC20(token).balanceOf(_getActor());
        uint256 maxPerEpoch = actorBalance / numEpochs;
        if (maxPerEpoch > 0) {
            amountPerEpoch = amountPerEpoch % (maxPerEpoch + 1);
        } else {
            amountPerEpoch = 0;
        }
        
        // Create amounts array
        uint256[] memory amounts = new uint256[](numEpochs);
        uint256 total = 0;
        for (uint256 i = 0; i < numEpochs; i++) {
            amounts[i] = amountPerEpoch;
            total += amountPerEpoch;
        }
        
        // Ensure approval is set for rewardsManager
        vm.prank(_getActor());
        MockERC20(token).approve(address(rewardsManager), total);
        
        rewardsManager_addBulkRewards(epochStart, epochEnd, vault, token, amounts);
    }

    /// @dev Clamped handler for claimReward - clamps epochId to past epochs
    function rewardsManager_claimReward_clamped(uint256 epochId, uint8 vaultIndex, uint8 userEntropy) public {
        // Clamp epochId to past epochs only (must be < currentEpoch)
        uint256 currentEpochId = rewardsManager.currentEpoch();
        if (currentEpochId <= 1) return; // No past epochs to claim
        
        epochId = (epochId % (currentEpochId - 1)) + 1;
        
        // Select vault from deployed vaults
        address vault = address(_getDeployedVault(vaultIndex));
        
        // Get the current asset (reward token)
        address token = _getAsset();
        
        // Select user from actors
        address[] memory actors = _getActors();
        address user = actors[userEntropy % actors.length];
        
        rewardsManager_claimReward(epochId, vault, token, user);
    }

    /// @dev Clamped handler for claimRewardEmitting - clamps epochId to past epochs
    function rewardsManager_claimRewardEmitting_clamped(uint256 epochId, uint8 vaultIndex, uint8 userEntropy) public {
        // Clamp epochId to past epochs only (must be < currentEpoch)
        uint256 currentEpochId = rewardsManager.currentEpoch();
        if (currentEpochId <= 1) return; // No past epochs to claim
        
        epochId = (epochId % (currentEpochId - 1)) + 1;
        
        // Select vault from deployed vaults
        address vault = address(_getDeployedVault(vaultIndex));
        
        // Get the current asset (reward token)
        address token = _getAsset();
        
        // Select user from actors
        address[] memory actors = _getActors();
        address user = actors[userEntropy % actors.length];
        
        rewardsManager_claimRewardEmitting(epochId, vault, token, user);
    }

    /// @dev Clamped handler for claimRewardReferenceEmitting - clamps epochId to past epochs
    function rewardsManager_claimRewardReferenceEmitting_clamped(uint256 epochId, uint8 vaultIndex, uint8 userEntropy) public {
        // Clamp epochId to past epochs only (must be < currentEpoch)
        uint256 currentEpochId = rewardsManager.currentEpoch();
        if (currentEpochId <= 1) return; // No past epochs to claim
        
        epochId = (epochId % (currentEpochId - 1)) + 1;
        
        // Select vault from deployed vaults
        address vault = address(_getDeployedVault(vaultIndex));
        
        // Get the current asset (reward token)
        address token = _getAsset();
        
        // Select user from actors
        address[] memory actors = _getActors();
        address user = actors[userEntropy % actors.length];
        
        rewardsManager_claimRewardReferenceEmitting(epochId, vault, token, user);
    }

    /// @dev Clamped handler for claimBulkTokensOverMultipleEpochs
    function rewardsManager_claimBulkTokensOverMultipleEpochs_clamped(uint256 epochStart, uint256 epochEnd, uint8 vaultIndex, uint8 userEntropy) public {
        // Clamp to past epochs only
        uint256 currentEpochId = rewardsManager.currentEpoch();
        if (currentEpochId <= 1) return; // No past epochs to claim
        
        uint256 maxPastEpoch = currentEpochId - 1;
        
        // Clamp epochStart to valid range
        epochStart = (epochStart % maxPastEpoch) + 1;
        
        // Clamp epochEnd to be >= epochStart and <= maxPastEpoch
        if (epochEnd < epochStart) epochEnd = epochStart;
        epochEnd = epochStart + (epochEnd % (maxPastEpoch - epochStart + 1));
        
        // Select vault from deployed vaults
        address vault = address(_getDeployedVault(vaultIndex));
        
        // Create tokens array with current asset
        address[] memory tokens = new address[](1);
        tokens[0] = _getAsset();
        
        // Select user from actors
        address[] memory actors = _getActors();
        address user = actors[userEntropy % actors.length];
        
        rewardsManager_claimBulkTokensOverMultipleEpochs(epochStart, epochEnd, vault, tokens, user);
    }

    /// @dev Clamped handler for claimRewards - simplified single-element arrays
    function rewardsManager_claimRewards_clamped(uint256 epochId, uint8 vaultIndex, uint8 userEntropy) public {
        // Clamp epochId to past epochs only (must be < currentEpoch)
        uint256 currentEpochId = rewardsManager.currentEpoch();
        if (currentEpochId <= 1) return; // No past epochs to claim
        
        epochId = (epochId % (currentEpochId - 1)) + 1;
        
        // Select vault from deployed vaults
        address vault = address(_getDeployedVault(vaultIndex));
        
        // Create arrays with single element
        uint256[] memory epochsToClaim = new uint256[](1);
        epochsToClaim[0] = epochId;
        
        address[] memory vaultsArr = new address[](1);
        vaultsArr[0] = vault;
        
        address[] memory tokens = new address[](1);
        tokens[0] = _getAsset();
        
        // Select user from actors
        address[] memory actors = _getActors();
        address[] memory users = new address[](1);
        users[0] = actors[userEntropy % actors.length];
        
        rewardsManager_claimRewards(epochsToClaim, vaultsArr, tokens, users);
    }

    /// @dev Clamped handler for MockVault deposit (simulates notifyTransfer with from=address(0))
    function mockVault_deposit_clamped(uint256 amount, uint8 vaultIndex, uint8 userEntropy) public {
        // Select vault from deployed vaults
        MockVault vault = _getDeployedVault(vaultIndex);
        
        // Select user from actors
        address[] memory actors = _getActors();
        address user = actors[userEntropy % actors.length];
        
        // Clamp amount - use a reasonable range for deposits
        // Since this is simulating balance tracking, not actual token transfers
        amount = amount % (type(uint128).max + 1);
        
        vault.deposit(user, amount);
    }

    /// @dev Clamped handler for MockVault withdraw
    function mockVault_withdraw_clamped(uint256 amount, uint8 vaultIndex, uint8 userEntropy) public {
        // Select vault from deployed vaults
        MockVault vault = _getDeployedVault(vaultIndex);
        
        // Select user from actors
        address[] memory actors = _getActors();
        address user = actors[userEntropy % actors.length];
        
        // Clamp amount to user's shares in the current epoch for this vault
        uint256 currentEpochId = rewardsManager.currentEpoch();
        uint256 userShares = rewardsManager.shares(currentEpochId, address(vault), user);
        
        if (userShares > 0) {
            amount = amount % (userShares + 1);
        } else {
            amount = 0;
        }
        
        vault.withdraw(user, amount);
    }

    /// @dev Clamped handler for MockVault transfer
    function mockVault_transfer_clamped(uint256 amount, uint8 vaultIndex, uint8 fromEntropy, uint8 toEntropy) public {
        // Select vault from deployed vaults
        MockVault vault = _getDeployedVault(vaultIndex);
        
        // Select from and to users - ensure they are different
        address[] memory actors = _getActors();
        address from = actors[fromEntropy % actors.length];
        address to = actors[toEntropy % actors.length];
        
        // If from == to, skip (contract requires different addresses)
        if (from == to) return;
        
        // Clamp amount to sender's shares in the current epoch for this vault
        uint256 currentEpochId = rewardsManager.currentEpoch();
        uint256 fromShares = rewardsManager.shares(currentEpochId, address(vault), from);
        
        if (fromShares > 0) {
            amount = amount % (fromShares + 1);
        } else {
            amount = 0;
        }
        
        vault.transfer(from, to, amount);
    }

    /// @dev Clamped handler for reap - uses stored OptimizedClaimParams
    function rewardsManager_reap_clamped() public {
        rewardsManager_reap(_getOptimizedClaimParams());
    }

    /// @dev Clamped handler for tear - uses stored OptimizedClaimParams
    function rewardsManager_tear_clamped() public {
        rewardsManager_tear(_getOptimizedClaimParams());
    }


    /// AUTO GENERATED TARGET FUNCTIONS - WARNING: DO NOT DELETE OR MODIFY THIS LINE ///

    function rewardsManager_accrueUser(uint256 epochId, address vault, address user) public asActor {
        rewardsManager.accrueUser(epochId, vault, user);
    }

    function rewardsManager_accrueVault(uint256 epochId, address vault) public asActor {
        rewardsManager.accrueVault(epochId, vault);
    }

    function rewardsManager_addBulkRewards(uint256 epochStart, uint256 epochEnd, address vault, address token, uint256[] memory amounts) public asActor {
        rewardsManager.addBulkRewards(epochStart, epochEnd, vault, token, amounts);
    }

    function rewardsManager_addBulkRewardsLinearly(uint256 epochStart, uint256 epochEnd, address vault, address token, uint256 total) public asActor {
        rewardsManager.addBulkRewardsLinearly(epochStart, epochEnd, vault, token, total);
    }

    function rewardsManager_addReward(uint256 epochId, address vault, address token, uint256 amount) public asActor {
        rewardsManager.addReward(epochId, vault, token, amount);
    }

    function rewardsManager_claimBulkTokensOverMultipleEpochs(uint256 epochStart, uint256 epochEnd, address vault, address[] memory tokens, address user) public asActor {
        rewardsManager.claimBulkTokensOverMultipleEpochs(epochStart, epochEnd, vault, tokens, user);
    }

    function rewardsManager_claimReward(uint256 epochId, address vault, address token, address user) public asActor {
        rewardsManager.claimReward(epochId, vault, token, user);
    }

    function rewardsManager_claimRewardEmitting(uint256 epochId, address vault, address token, address user) public asActor {
        rewardsManager.claimRewardEmitting(epochId, vault, token, user);
    }

    function rewardsManager_claimRewardReferenceEmitting(uint256 epochId, address vault, address token, address user) public asActor {
        rewardsManager.claimRewardReferenceEmitting(epochId, vault, token, user);
    }

    function rewardsManager_claimRewards(uint256[] memory epochsToClaim, address[] memory vaults, address[] memory tokens, address[] memory users) public asActor {
        rewardsManager.claimRewards(epochsToClaim, vaults, tokens, users);
    }

    function rewardsManager_notifyTransfer(address from, address to, uint256 amount) public asActor {
        rewardsManager.notifyTransfer(from, to, amount);
    }

    function rewardsManager_reap(RewardsManager.OptimizedClaimParams memory params) public asActor {
        rewardsManager.reap(params);
    }

    function rewardsManager_tear(RewardsManager.OptimizedClaimParams memory params) public asActor {
        rewardsManager.tear(params);
    }
}