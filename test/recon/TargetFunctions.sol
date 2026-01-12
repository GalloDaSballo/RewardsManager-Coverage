// SPDX-License-Identifier: GPL-2.0
pragma solidity ^0.8.0;

// Chimera deps
import {vm} from "@chimera/Hevm.sol";

// Helpers
import {Panic} from "@recon/Panic.sol";

// Targets
// NOTE: Always import and apply them in alphabetical order, so much easier to debug!
import { AdminTargets } from "./targets/AdminTargets.sol";
import { DoomsdayTargets } from "./targets/DoomsdayTargets.sol";
import { ManagersTargets } from "./targets/ManagersTargets.sol";
import { RewardsManagerTargets } from "./targets/RewardsManagerTargets.sol";

// Setup types needed for coverage fix handlers
import { MockVault } from "./Setup.sol";
import {MockERC20} from "@recon/MockERC20.sol";

// Dynamic deploy contract types

abstract contract TargetFunctions is
    AdminTargets,
    DoomsdayTargets,
    ManagersTargets,
    RewardsManagerTargets
{
    /// CUSTOM TARGET FUNCTIONS - Add your own target functions here ///

    // ============================================
    // SHORTCUT HANDLERS FOR PATH COVERAGE
    // ============================================

    // --- rewardsManager_accrueVault shortcuts ---
    // PATH 0: lastAccruedTimestamp == 0 && epochId != 1 && lastAccrueEpoch != 0 && lastKnownTotalSupply == 0 && shouldUpdate && lastAccrueTime < epochData.endTimestamp && lastAccrueTime == 0 && timeLeftToAccrue == 0
    // Key conditions: neverAccrued, notFirstEpoch, priorEpochAccrued, zeroSupply, timeExpired
    function shortcut_accrueVault_neverAccrued_notFirstEpoch_priorEpochWithZeroSupply(
        uint256 depositAmount,
        uint8 vaultIndex
    ) public {
        // 1. Deposit in epoch 1 to establish activity in the vault
        mockVault_deposit_clamped(depositAmount, vaultIndex, 0);
        
        // 2. Warp to epoch 2
        helper_warpToNextEpoch();
        
        // 3. Accrue vault for epoch 1 (sets lastAccruedTimestamp[1] != 0)
        address vault = address(_getDeployedVault(vaultIndex));
        rewardsManager_accrueVault(1, vault);
        
        // 4. Withdraw all to make totalSupply == 0 
        mockVault_withdraw_clamped(type(uint256).max, vaultIndex, 0);
        
        // 5. Warp past epoch 2 end to ensure timeLeftToAccrue == 0
        helper_warpToNextEpoch();
        helper_warpToNextEpoch();
        
        // 6. Call accrueVault for epoch 2 (lastAccruedTimestamp[2] == 0 but lastAccruedTimestamp[1] != 0)
        rewardsManager_accrueVault(2, vault);
    }

    // PATH 1: lastAccruedTimestamp != 0 && !(shouldUpdate) && lastAccrueTime >= epochData.endTimestamp && timeLeftToAccrue != 0
    // Key conditions: alreadyAccrued, afterEpochEnd, hasTimeLeft
    function shortcut_accrueVault_alreadyAccrued_afterEpochEnd(
        uint256 depositAmount,
        uint8 vaultIndex
    ) public {
        // 1. Deposit to establish balance
        mockVault_deposit_clamped(depositAmount, vaultIndex, 0);
        
        // 2. Warp past epoch end
        helper_warpToNextEpoch();
        
        // 3. Accrue vault to set lastAccruedTimestamp
        address vault = address(_getDeployedVault(vaultIndex));
        rewardsManager_accrueVault(1, vault);
        
        // 4. Call accrueVault again for same epoch (already accrued)
        rewardsManager_accrueVault(1, vault);
    }

    // PATH 2: lastAccruedTimestamp == 0 && epochId == 1 && shouldUpdate && lastAccrueTime < epochData.endTimestamp && lastAccrueTime != 0 && timeLeftToAccrue == 0
    // Key conditions: neverAccrued, firstEpoch, partiallyAccrued, timeExpired
    function shortcut_accrueVault_firstEpoch_neverAccrued_timeExpired(
        uint256 depositAmount,
        uint8 vaultIndex
    ) public {
        // 1. Deposit to establish totalSupply in epoch 1
        mockVault_deposit_clamped(depositAmount, vaultIndex, 0);
        
        // 2. Warp past epoch 1 end (timeLeftToAccrue == 0)
        helper_warpToNextEpoch();
        
        // 3. Call accrueVault for epoch 1 (lastAccruedTimestamp[1] == 0, epochId == 1)
        address vault = address(_getDeployedVault(vaultIndex));
        rewardsManager_accrueVault(1, vault);
    }

    // PATH 3: lastAccruedTimestamp == 0 && epochId != 1 && lastAccrueEpoch == 0 && shouldUpdate && lastAccrueTime >= epochData.endTimestamp && timeLeftToAccrue == 0
    // Key conditions: neverAccrued, notFirstEpoch, noPriorAccrual, expired
    function shortcut_accrueVault_neverAccrued_notFirstEpoch_noPriorAccrual(
        uint8 vaultIndex
    ) public {
        // 1. Warp past multiple epochs without any deposits
        helper_warpToNextEpoch();
        helper_warpToNextEpoch();
        
        // 2. Call accrueVault for epoch 2 (no prior activity)
        address vault = address(_getDeployedVault(vaultIndex));
        rewardsManager_accrueVault(2, vault);
    }

    // PATH 4: lastAccruedTimestamp == 0 && epochId != 1 && lastAccrueEpoch != 0 && lastKnownTotalSupply != 0 && shouldUpdate && lastAccrueTime >= epochData.endTimestamp && timeLeftToAccrue == 0
    // Key conditions: neverAccrued, notFirstEpoch, priorEpochAccrued, hasSupply, expired
    function shortcut_accrueVault_neverAccrued_notFirstEpoch_priorEpochWithSupply(
        uint256 depositAmount,
        uint8 vaultIndex
    ) public {
        // 1. Deposit to establish totalSupply
        mockVault_deposit_clamped(depositAmount, vaultIndex, 0);
        
        // 2. Warp to next epoch
        helper_warpToNextEpoch();
        
        // 3. Accrue vault for epoch 1
        address vault = address(_getDeployedVault(vaultIndex));
        rewardsManager_accrueVault(1, vault);
        
        // 4. Warp past epoch 2 end
        helper_warpToNextEpoch();
        helper_warpToNextEpoch();
        
        // 5. Call accrueVault for epoch 2 (inherits supply from epoch 1)
        rewardsManager_accrueVault(2, vault);
    }

    // --- rewardsManager_accrueUser shortcuts ---
    // PATH 0: lastUserAccrueTimestamp == 0 && epochId != 1 && lastBalanceChangeEpoch == 0 && shouldUpdate && currentBalance != 0 && lastBalanceChangeTime < epochData.endTimestamp && lastBalanceChangeTime == 0 && timeLeftToAccrue == 0
    // Key conditions: neverAccruedUser, notFirstEpoch, noPriorBalance, hasBalance, expired
    function shortcut_accrueUser_neverAccrued_notFirstEpoch_noPriorBalance(
        uint256 depositAmount,
        uint8 vaultIndex,
        uint8 userEntropy
    ) public {
        // 1. Warp to epoch 2
        helper_warpToNextEpoch();
        
        // 2. Deposit in epoch 2
        mockVault_deposit_clamped(depositAmount, vaultIndex, userEntropy);
        
        // 3. Warp past epoch 2 end
        helper_warpToNextEpoch();
        helper_warpToNextEpoch();
        
        // 4. Call accrueUser for epoch 2
        address vault = address(_getDeployedVault(vaultIndex));
        address[] memory actors = _getActors();
        address user = actors[userEntropy % actors.length];
        rewardsManager_accrueUser(2, vault, user);
    }

    // PATH 1: lastUserAccrueTimestamp != 0 && !(shouldUpdate) && currentBalance != 0 && lastBalanceChangeTime >= epochData.endTimestamp && timeLeftToAccrue != 0
    // Key conditions: alreadyAccruedUser, hasBalance, afterEnd
    function shortcut_accrueUser_alreadyAccrued_afterEnd(
        uint256 depositAmount,
        uint8 vaultIndex,
        uint8 userEntropy
    ) public {
        // 1. Deposit
        mockVault_deposit_clamped(depositAmount, vaultIndex, userEntropy);
        
        // 2. Warp past epoch end
        helper_warpToNextEpoch();
        
        // 3. Accrue user
        address vault = address(_getDeployedVault(vaultIndex));
        address[] memory actors = _getActors();
        address user = actors[userEntropy % actors.length];
        rewardsManager_accrueUser(1, vault, user);
        
        // 4. Call accrueUser again (already accrued)
        rewardsManager_accrueUser(1, vault, user);
    }

    // PATH 2: lastUserAccrueTimestamp == 0 && epochId == 1 && shouldUpdate && currentBalance == 0
    // Key conditions: neverAccruedUser, firstEpoch, noBalance
    function shortcut_accrueUser_firstEpoch_noBalance(
        uint8 vaultIndex,
        uint8 userEntropy
    ) public {
        // Just call accrueUser for epoch 1 with no prior deposits
        address vault = address(_getDeployedVault(vaultIndex));
        address[] memory actors = _getActors();
        address user = actors[userEntropy % actors.length];
        rewardsManager_accrueUser(1, vault, user);
    }

    // PATH 3: lastUserAccrueTimestamp == 0 && epochId != 1 && lastBalanceChangeEpoch != 0 && shouldUpdate && currentBalance != 0 && lastBalanceChangeTime < epochData.endTimestamp && lastBalanceChangeTime != 0 && timeLeftToAccrue == 0
    // Key conditions: neverAccruedUser, notFirstEpoch, priorBalance, hasBalance, partialAccrue, expired
    function shortcut_accrueUser_notFirstEpoch_priorBalance_expired(
        uint256 depositAmount,
        uint8 vaultIndex,
        uint8 userEntropy
    ) public {
        // 1. Deposit in epoch 1
        mockVault_deposit_clamped(depositAmount, vaultIndex, userEntropy);
        
        // 2. Accrue user in epoch 1 to establish lastUserAccrueTimestamp[1]
        address vault = address(_getDeployedVault(vaultIndex));
        address[] memory actors = _getActors();
        address user = actors[userEntropy % actors.length];
        rewardsManager_accrueUser(1, vault, user);
        
        // 3. Warp past epoch 2 end
        helper_warpToNextEpoch();
        helper_warpToNextEpoch();
        
        // 4. Call accrueUser for epoch 2 (lastUserAccrueTimestamp[2] == 0, but lastUserAccrueTimestamp[1] != 0)
        rewardsManager_accrueUser(2, vault, user);
    }

    // --- rewardsManager_claimReward shortcuts ---
    // PATH 0: Complex path with userEpochTotalPoints != 0 and token transfer
    // Key conditions: hasUserPoints, neverAccruedUser, notFirstEpoch, priorBalanceEpochZero, hasRewards
    function shortcut_claimReward_hasPoints_hasRewards(
        uint256 depositAmount,
        uint256 rewardAmount,
        uint8 vaultIndex,
        uint8 userEntropy
    ) public {
        address vault = address(_getDeployedVault(vaultIndex));
        address[] memory actors = _getActors();
        address user = actors[userEntropy % actors.length];
        
        // 1. Deposit to establish balance
        mockVault_deposit_clamped(depositAmount, vaultIndex, userEntropy);
        
        // 2. Add reward for epoch 1
        rewardsManager_addReward_clamped(0, vaultIndex, rewardAmount);
        
        // 3. Warp past epoch 1 end
        helper_warpToNextEpoch();
        
        // 4. Claim reward
        address token = _getAsset();
        rewardsManager_claimReward(1, vault, token, user);
    }

    // PATH 2: userInfo.userEpochTotalPoints == 0 - nothing to claim
    // Key conditions: noUserPoints, firstEpoch
    function shortcut_claimReward_noPoints_firstEpoch(
        uint8 vaultIndex,
        uint8 userEntropy
    ) public {
        // 1. Warp past epoch 1 without any deposits
        helper_warpToNextEpoch();
        
        // 2. Try to claim (should return early due to zero points)
        address vault = address(_getDeployedVault(vaultIndex));
        address[] memory actors = _getActors();
        address user = actors[userEntropy % actors.length];
        address token = _getAsset();
        rewardsManager_claimReward(1, vault, token, user);
    }

    // --- rewardsManager_claimRewardEmitting shortcuts ---
    // PATH 0: userInfo.userEpochTotalPoints == 0, neverAccruedUser, notFirstEpoch, priorBalanceEpochZero
    function shortcut_claimRewardEmitting_noPoints_notFirstEpoch(
        uint8 vaultIndex,
        uint8 userEntropy
    ) public {
        // 1. Warp past multiple epochs without deposits
        helper_warpToNextEpoch();
        helper_warpToNextEpoch();
        
        // 2. Try to claim emitting
        address vault = address(_getDeployedVault(vaultIndex));
        address[] memory actors = _getActors();
        address user = actors[userEntropy % actors.length];
        address token = _getAsset();
        rewardsManager_claimRewardEmitting(2, vault, token, user);
    }

    // PATH 2: userInfo.userEpochTotalPoints == 0, firstEpoch
    function shortcut_claimRewardEmitting_noPoints_firstEpoch(
        uint8 vaultIndex,
        uint8 userEntropy
    ) public {
        // 1. Warp past epoch 1
        helper_warpToNextEpoch();
        
        // 2. Try to claim emitting for epoch 1
        address vault = address(_getDeployedVault(vaultIndex));
        address[] memory actors = _getActors();
        address user = actors[userEntropy % actors.length];
        address token = _getAsset();
        rewardsManager_claimRewardEmitting(1, vault, token, user);
    }

    // --- rewardsManager_claimBulkTokensOverMultipleEpochs shortcuts ---
    // PATH 0: Complex path with accrual and rewards
    function shortcut_claimBulk_hasPoints_multipleEpochs(
        uint256 depositAmount,
        uint256 rewardAmount,
        uint8 vaultIndex,
        uint8 userEntropy
    ) public {
        address vault = address(_getDeployedVault(vaultIndex));
        address[] memory actors = _getActors();
        address user = actors[userEntropy % actors.length];
        
        // 1. Deposit in epoch 1
        mockVault_deposit_clamped(depositAmount, vaultIndex, userEntropy);
        
        // 2. Add reward for epoch 1
        rewardsManager_addReward_clamped(0, vaultIndex, rewardAmount);
        
        // 3. Warp to epoch 2
        helper_warpToNextEpoch();
        
        // 4. Add reward for epoch 2
        rewardsManager_addReward_clamped(0, vaultIndex, rewardAmount);
        
        // 5. Warp past epoch 2
        helper_warpToNextEpoch();
        
        // 6. Claim bulk
        address[] memory tokens = new address[](1);
        tokens[0] = _getAsset();
        rewardsManager_claimBulkTokensOverMultipleEpochs(1, 2, vault, tokens, user);
    }

    // --- rewardsManager_addReward shortcuts ---
    // PATH 0: token.balanceOf(this) && token.safeTransferFrom && token.balanceOf(this)
    function shortcut_addReward_withBalance(
        uint256 amount,
        uint8 vaultIndex
    ) public {
        // Just call the clamped handler which handles approval
        rewardsManager_addReward_clamped(0, vaultIndex, amount);
    }

    // --- rewardsManager_addBulkRewards shortcuts ---
    // PATH 0: (totalEpochs == amounts.length) && token operations
    function shortcut_addBulkRewards_validAmounts(
        uint256 epochStart,
        uint256 numEpochs,
        uint8 vaultIndex,
        uint256 amountPerEpoch
    ) public {
        // Just call the clamped handler
        rewardsManager_addBulkRewards_clamped(epochStart, numEpochs, vaultIndex, amountPerEpoch);
    }

    // --- rewardsManager_addBulkRewardsLinearly shortcuts ---
    // PATH 0: token operations with linear distribution
    function shortcut_addBulkRewardsLinearly_validTotal(
        uint256 epochStart,
        uint256 epochEnd,
        uint8 vaultIndex,
        uint256 total
    ) public {
        // Just call the clamped handler
        rewardsManager_addBulkRewardsLinearly_clamped(epochStart, epochEnd, vaultIndex, total);
    }

    // --- rewardsManager_reap shortcuts ---
    // PATH 0: Complex path with user accrual and vault accrual
    function shortcut_reap_hasPoints_multipleEpochs(
        uint256 depositAmount,
        uint256 rewardAmount,
        uint8 vaultIndex
    ) public {
        // 1. Deposit as actor 0 (msg.sender for reap)
        switchActor(0);
        mockVault_deposit_clamped(depositAmount, vaultIndex, 0);
        
        // 2. Add reward for current epoch
        rewardsManager_addReward_clamped(0, vaultIndex, rewardAmount);
        
        // 3. Warp past epoch 1 end
        helper_warpToNextEpoch();
        
        // 4. Setup claim params and call reap
        helper_updateClaimParams(1, 1, vaultIndex);
        helper_addTokenToClaimParams(_getAsset());
        rewardsManager_reap_clamped();
    }

    // PATH 2: With prior balance in different epoch
    function shortcut_reap_priorBalance_differentEpochs(
        uint256 depositAmount,
        uint256 rewardAmount,
        uint8 vaultIndex
    ) public {
        // 1. Deposit in epoch 1
        switchActor(0);
        mockVault_deposit_clamped(depositAmount, vaultIndex, 0);
        
        // 2. Add reward for epoch 1
        rewardsManager_addReward_clamped(0, vaultIndex, rewardAmount);
        
        // 3. Warp to epoch 2
        helper_warpToNextEpoch();
        
        // 4. Add reward for epoch 2
        rewardsManager_addReward_clamped(0, vaultIndex, rewardAmount);
        
        // 5. Warp past epoch 2
        helper_warpToNextEpoch();
        
        // 6. Setup claim params for epochs 1-2 and call reap
        helper_updateClaimParams(1, 2, vaultIndex);
        helper_addTokenToClaimParams(_getAsset());
        rewardsManager_reap_clamped();
    }

    // --- rewardsManager_tear shortcuts ---
    // PATH 0: Complex path with contract accrual (self-emitting vault scenario)
    function shortcut_tear_hasPoints_withContractAccrual(
        uint256 depositAmount,
        uint256 rewardAmount,
        uint8 vaultIndex
    ) public {
        // 1. Deposit as actor 0
        switchActor(0);
        mockVault_deposit_clamped(depositAmount, vaultIndex, 0);
        
        // 2. Add reward for current epoch
        rewardsManager_addReward_clamped(0, vaultIndex, rewardAmount);
        
        // 3. Warp past epoch 1 end
        helper_warpToNextEpoch();
        
        // 4. Setup claim params and call tear
        helper_updateClaimParams(1, 1, vaultIndex);
        helper_addTokenToClaimParams(_getAsset());
        rewardsManager_tear_clamped();
    }

    // PATH 2: With prior balance in different epochs
    function shortcut_tear_priorBalance_multipleEpochs(
        uint256 depositAmount,
        uint256 rewardAmount,
        uint8 vaultIndex
    ) public {
        // 1. Deposit in epoch 1
        switchActor(0);
        mockVault_deposit_clamped(depositAmount, vaultIndex, 0);
        
        // 2. Add reward for epoch 1
        rewardsManager_addReward_clamped(0, vaultIndex, rewardAmount);
        
        // 3. Warp to epoch 2
        helper_warpToNextEpoch();
        
        // 4. Add reward for epoch 2
        rewardsManager_addReward_clamped(0, vaultIndex, rewardAmount);
        
        // 5. Warp past epoch 2
        helper_warpToNextEpoch();
        
        // 6. Setup claim params and call tear
        helper_updateClaimParams(1, 2, vaultIndex);
        helper_addTokenToClaimParams(_getAsset());
        rewardsManager_tear_clamped();
    }

    // --- mockVault_deposit_clamped shortcut ---
    // PATH 0: rewardsManager.notifyTransfer(0, user, amount)
    function shortcut_mockVault_deposit_withNotifyTransfer(
        uint256 amount,
        uint8 vaultIndex,
        uint8 userEntropy
    ) public {
        // This path is already covered by the mockVault_deposit_clamped handler itself
        mockVault_deposit_clamped(amount, vaultIndex, userEntropy);
    }

    // ============================================
    // COVERAGE FIX HANDLERS - Phase 4
    // Target: User Points Zero - Claim Logic Not Reached
    // Root Cause: Users don't have accumulated points when claims are called
    // Fix: Ensure proper epoch lifecycle with point accumulation
    // ============================================

    /// @dev Fix for reap coverage - ensures user has points before claiming
    /// Key insight: points = balance * time_in_epoch, need BOTH balance AND time
    /// Enhanced version with explicit epoch tracking
    function covfix_reap_withPoints(
        uint256 depositAmount,
        uint256 rewardAmount,
        uint8 vaultIndex
    ) public {
        // Clamp deposit amount to reasonable values
        depositAmount = (depositAmount % 1e20) + 1e18; // At least 1 token
        rewardAmount = (rewardAmount % 1e20) + 1e18; // At least 1 token reward

        address vault = address(_getDeployedVault(vaultIndex));
        
        // Track the epoch we're depositing in
        uint256 depositEpoch = rewardsManager.currentEpoch();
        
        // 1. Switch to actor 0 who will be msg.sender for reap
        switchActor(0);
        
        // 2. Deposit at the START of the epoch - this establishes balance
        MockVault(vault).deposit(_getActor(), depositAmount);
        
        // 3. Add rewards for the deposit epoch (not using clamped to ensure correct epoch)
        address token = _getAsset();
        vm.prank(_getActor());
        MockERC20(token).approve(address(rewardsManager), rewardAmount);
        rewardsManager_addReward(depositEpoch, vault, token, rewardAmount);
        
        // 4. Warp past the deposit epoch end so it becomes claimable
        // Need to be in epoch (depositEpoch + 1) or later
        vm.warp(block.timestamp + SECONDS_PER_EPOCH + 1);
        
        // Verify we're past the deposit epoch
        require(rewardsManager.currentEpoch() > depositEpoch, "Not past deposit epoch");
        
        // 5. Setup claim params and call reap
        helper_updateClaimParams(depositEpoch, depositEpoch, vaultIndex);
        helper_clearClaimParamsTokens();
        helper_addTokenToClaimParams(token);
        rewardsManager_reap_clamped();
    }

    /// @dev Fix for tear coverage - same as reap but for self-emitting vault scenario
    function covfix_tear_withPoints(
        uint256 depositAmount,
        uint256 rewardAmount,
        uint8 vaultIndex
    ) public {
        depositAmount = (depositAmount % 1e20) + 1e18;
        rewardAmount = (rewardAmount % 1e20) + 1e18;

        address vault = address(_getDeployedVault(vaultIndex));
        uint256 depositEpoch = rewardsManager.currentEpoch();
        
        switchActor(0);
        
        // Deposit at start of epoch
        MockVault(vault).deposit(_getActor(), depositAmount);
        
        // Add rewards for the deposit epoch
        address token = _getAsset();
        vm.prank(_getActor());
        MockERC20(token).approve(address(rewardsManager), rewardAmount);
        rewardsManager_addReward(depositEpoch, vault, token, rewardAmount);
        
        // Warp past epoch end
        vm.warp(block.timestamp + SECONDS_PER_EPOCH + 1);
        require(rewardsManager.currentEpoch() > depositEpoch, "Not past deposit epoch");
        
        // Setup and call tear
        helper_updateClaimParams(depositEpoch, depositEpoch, vaultIndex);
        helper_clearClaimParamsTokens();
        helper_addTokenToClaimParams(token);
        rewardsManager_tear_clamped();
    }

    /// @dev Fix for claimBulkTokensOverMultipleEpochs coverage
    function covfix_claimBulk_withPoints(
        uint256 depositAmount,
        uint256 rewardAmount,
        uint8 vaultIndex,
        uint8 userEntropy
    ) public {
        depositAmount = (depositAmount % 1e20) + 1e18;
        rewardAmount = (rewardAmount % 1e20) + 1e18;

        address vault = address(_getDeployedVault(vaultIndex));
        address[] memory actors = _getActors();
        address user = actors[userEntropy % actors.length];
        uint256 depositEpoch = rewardsManager.currentEpoch();
        
        // 1. Deposit for the user at start of epoch
        MockVault(vault).deposit(user, depositAmount);
        
        // 2. Add rewards for deposit epoch
        address token = _getAsset();
        vm.prank(_getActor());
        MockERC20(token).approve(address(rewardsManager), rewardAmount);
        rewardsManager_addReward(depositEpoch, vault, token, rewardAmount);
        
        // 3. Warp past epoch end
        vm.warp(block.timestamp + SECONDS_PER_EPOCH + 1);
        require(rewardsManager.currentEpoch() > depositEpoch, "Not past deposit epoch");
        
        // 4. Call claimBulkTokensOverMultipleEpochs
        address[] memory tokens = new address[](1);
        tokens[0] = token;
        rewardsManager_claimBulkTokensOverMultipleEpochs(depositEpoch, depositEpoch, vault, tokens, user);
    }

    /// @dev Fix for claimReward coverage - single epoch single token claim
    function covfix_claimReward_withPoints(
        uint256 depositAmount,
        uint256 rewardAmount,
        uint8 vaultIndex,
        uint8 userEntropy
    ) public {
        depositAmount = (depositAmount % 1e20) + 1e18;
        rewardAmount = (rewardAmount % 1e20) + 1e18;

        address vault = address(_getDeployedVault(vaultIndex));
        address[] memory actors = _getActors();
        address user = actors[userEntropy % actors.length];
        address token = _getAsset();
        uint256 depositEpoch = rewardsManager.currentEpoch();
        
        // 1. Deposit for user
        MockVault(vault).deposit(user, depositAmount);
        
        // 2. Add rewards for deposit epoch
        vm.prank(_getActor());
        MockERC20(token).approve(address(rewardsManager), rewardAmount);
        rewardsManager_addReward(depositEpoch, vault, token, rewardAmount);
        
        // 3. Warp past epoch end
        vm.warp(block.timestamp + SECONDS_PER_EPOCH + 1);
        require(rewardsManager.currentEpoch() > depositEpoch, "Not past deposit epoch");
        
        // 4. Claim
        rewardsManager_claimReward(depositEpoch, vault, token, user);
    }

    /// @dev Fix for claimRewardEmitting coverage
    function covfix_claimRewardEmitting_withPoints(
        uint256 depositAmount,
        uint256 rewardAmount,
        uint8 vaultIndex,
        uint8 userEntropy
    ) public {
        depositAmount = (depositAmount % 1e20) + 1e18;
        rewardAmount = (rewardAmount % 1e20) + 1e18;

        address vault = address(_getDeployedVault(vaultIndex));
        address[] memory actors = _getActors();
        address user = actors[userEntropy % actors.length];
        address token = _getAsset();
        uint256 depositEpoch = rewardsManager.currentEpoch();
        
        // 1. Deposit for user
        MockVault(vault).deposit(user, depositAmount);
        
        // 2. Add rewards for deposit epoch
        vm.prank(_getActor());
        MockERC20(token).approve(address(rewardsManager), rewardAmount);
        rewardsManager_addReward(depositEpoch, vault, token, rewardAmount);
        
        // 3. Warp past epoch end
        vm.warp(block.timestamp + SECONDS_PER_EPOCH + 1);
        require(rewardsManager.currentEpoch() > depositEpoch, "Not past deposit epoch");
        
        // 4. Claim using emitting variant
        rewardsManager_claimRewardEmitting(depositEpoch, vault, token, user);
    }

    /// @dev Fix for claimRewardReferenceEmitting coverage
    function covfix_claimRewardReferenceEmitting_withPoints(
        uint256 depositAmount,
        uint256 rewardAmount,
        uint8 vaultIndex,
        uint8 userEntropy
    ) public {
        depositAmount = (depositAmount % 1e20) + 1e18;
        rewardAmount = (rewardAmount % 1e20) + 1e18;

        address vault = address(_getDeployedVault(vaultIndex));
        address[] memory actors = _getActors();
        address user = actors[userEntropy % actors.length];
        address token = _getAsset();
        uint256 depositEpoch = rewardsManager.currentEpoch();
        
        // 1. Deposit for user
        MockVault(vault).deposit(user, depositAmount);
        
        // 2. Add rewards for deposit epoch
        vm.prank(_getActor());
        MockERC20(token).approve(address(rewardsManager), rewardAmount);
        rewardsManager_addReward(depositEpoch, vault, token, rewardAmount);
        
        // 3. Warp past epoch end
        vm.warp(block.timestamp + SECONDS_PER_EPOCH + 1);
        require(rewardsManager.currentEpoch() > depositEpoch, "Not past deposit epoch");
        
        // 4. Claim using reference emitting variant
        rewardsManager_claimRewardReferenceEmitting(depositEpoch, vault, token, user);
    }

    // ============================================
    // COVERAGE FIX HANDLERS - Phase 4
    // Target: accrueUser timeLeftToAccrue == 0 branch
    // Root Cause: Never reaching the state where user has balance but already accrued past epoch end
    // Fix: Accrue twice for the same past epoch
    // ============================================

    /// @dev Fix for accrueUser timeLeftToAccrue == 0 branch (lines 405-406)
    /// This requires: currentBalance > 0 AND timeLeftToAccrue == 0
    /// timeLeftToAccrue == 0 when lastUserAccrueTimestamp >= epochData.endTimestamp
    function covfix_accrueUser_zeroTimeLeft(
        uint256 depositAmount,
        uint8 vaultIndex,
        uint8 userEntropy
    ) public {
        depositAmount = (depositAmount % 1e20) + 1e18;

        address vault = address(_getDeployedVault(vaultIndex));
        address[] memory actors = _getActors();
        address user = actors[userEntropy % actors.length];
        uint256 depositEpoch = rewardsManager.currentEpoch();
        
        // 1. Deposit for user in current epoch (establishes balance)
        MockVault(vault).deposit(user, depositAmount);
        
        // 2. Warp past the deposit epoch end
        vm.warp(block.timestamp + SECONDS_PER_EPOCH + 1);
        require(rewardsManager.currentEpoch() > depositEpoch, "Not past deposit epoch");
        
        // 3. First call to accrueUser for deposit epoch
        // This sets lastUserAccrueTimestamp[depositEpoch][vault][user] = block.timestamp (which is > epoch.end)
        // It also calculates and stores points for the full epoch duration
        rewardsManager_accrueUser(depositEpoch, vault, user);
        
        // 4. Second call to accrueUser for the SAME deposit epoch
        // Now: currentBalance > 0 (from step 1, balance was preserved from deposit)
        // AND: lastUserAccrueTimestamp >= epochData.endTimestamp (from step 3, it was set to block.timestamp which is past epoch end)
        // So: timeLeftToAccrue will be 0, hitting lines 405-406
        rewardsManager_accrueUser(depositEpoch, vault, user);
    }

    /// @dev Alternative fix - accrue user multiple times after epoch ends
    /// Uses a different epoch setup to ensure the branch is hit
    function covfix_accrueUser_zeroTimeLeft_v2(
        uint256 depositAmount,
        uint8 vaultIndex,
        uint8 userEntropy
    ) public {
        depositAmount = (depositAmount % 1e20) + 1e18;

        address vault = address(_getDeployedVault(vaultIndex));
        address[] memory actors = _getActors();
        address user = actors[userEntropy % actors.length];
        uint256 depositEpoch = rewardsManager.currentEpoch();
        
        // 1. Deposit
        MockVault(vault).deposit(user, depositAmount);
        
        // 2. Let some time pass within the epoch (optional accrual point)
        vm.warp(block.timestamp + SECONDS_PER_EPOCH / 2);
        
        // 3. Accrue once - this is still within the epoch, so it accrues partial points
        // This sets lastUserAccrueTimestamp to current block.timestamp (mid-epoch)
        rewardsManager_accrueUser(depositEpoch, vault, user);
        
        // 4. Warp past epoch end  
        vm.warp(block.timestamp + SECONDS_PER_EPOCH);
        require(rewardsManager.currentEpoch() > depositEpoch, "Not past deposit epoch");
        
        // 5. Accrue again - this will accrue remaining time (from mid-epoch to epoch end)
        // Sets lastUserAccrueTimestamp to current block.timestamp (past epoch end)
        rewardsManager_accrueUser(depositEpoch, vault, user);
        
        // 6. Third accrue for same epoch - this one MUST hit the timeLeftToAccrue == 0 branch
        // because lastUserAccrueTimestamp is now >= epochData.endTimestamp
        rewardsManager_accrueUser(depositEpoch, vault, user);
    }

    /// @dev Minimal version that just triggers the branch directly
    function covfix_accrueUser_zeroTimeLeft_minimal(uint8 vaultIndex, uint8 userEntropy) public {
        address vault = address(_getDeployedVault(vaultIndex));
        address[] memory actors = _getActors();
        address user = actors[userEntropy % actors.length];
        uint256 depositEpoch = rewardsManager.currentEpoch();
        
        // 1. Deposit a fixed amount
        MockVault(vault).deposit(user, 1e18);
        
        // 2. Warp past epoch
        vm.warp(block.timestamp + SECONDS_PER_EPOCH + 1);
        
        // 3. Accrue once (sets timestamp past epoch end)
        rewardsManager_accrueUser(depositEpoch, vault, user);
        
        // 4. Accrue again (hits timeLeftToAccrue == 0 branch)
        rewardsManager_accrueUser(depositEpoch, vault, user);
    }

    // ============================================
    // PHASE 5 COVERAGE FIX HANDLERS
    // Root Cause: The claim functions hit early return when userInfo.userEpochTotalPoints == 0
    // This happens when balance * timeLeftToAccrue = 0
    // Fix: Ensure deposit happens EARLY in an epoch (not at end), then warp past epoch end before claiming
    // ============================================

    /// @dev Shortcut for reap - ensures user has accumulated points by depositing early in epoch
    /// Path: userInfo.userEpochTotalPoints > 0 (reaches lines 1154-1186)
    function shortcut_reap_withAccumulatedPoints(
        uint256 depositAmount,
        uint256 rewardAmount,
        uint8 vaultIndex
    ) public {
        // Clamp to reasonable values
        depositAmount = (depositAmount % 1e20) + 1e18;
        rewardAmount = (rewardAmount % 1e20) + 1e18;
        
        address vault = address(_getDeployedVault(vaultIndex));
        address token = _getAsset();
        
        // Get current epoch BEFORE any operations
        uint256 depositEpoch = rewardsManager.currentEpoch();
        
        // 1. Switch to actor 0 who will call reap (reap uses msg.sender)
        switchActor(0);
        address actor = _getActor();
        
        // 2. Deposit at the START of the current epoch
        // This sets shares[depositEpoch][vault][actor] = depositAmount
        // And lastUserAccrueTimestamp[depositEpoch][vault][actor] = block.timestamp (early in epoch)
        MockVault(vault).deposit(actor, depositAmount);
        
        // 3. Add rewards for the deposit epoch
        vm.prank(actor);
        MockERC20(token).approve(address(rewardsManager), rewardAmount);
        rewardsManager_addReward(depositEpoch, vault, token, rewardAmount);
        
        // 4. Warp to AFTER the deposit epoch ends
        // This ensures when we claim, the epoch is complete and points are calculable
        // Points = balance * (epochEnd - lastUserAccrueTimestamp) 
        // Since we deposited early, this will be a large value
        uint256 epochData_endTimestamp = rewardsManager.getEpochData(depositEpoch).endTimestamp;
        vm.warp(epochData_endTimestamp + 1);
        
        // Verify we're past the deposit epoch
        require(rewardsManager.currentEpoch() > depositEpoch, "Should be past deposit epoch");
        
        // 5. Setup claim params and call reap
        helper_updateClaimParams(depositEpoch, depositEpoch, vaultIndex);
        helper_clearClaimParamsTokens();
        helper_addTokenToClaimParams(token);
        
        // 6. Call reap - this should now have userInfo.userEpochTotalPoints > 0
        rewardsManager_reap_clamped();
    }

    /// @dev Shortcut for tear - ensures user has accumulated points (same logic as reap)
    /// Path: userInfo.userEpochTotalPoints > 0 (reaches lines 1267-1296)  
    function shortcut_tear_withAccumulatedPoints(
        uint256 depositAmount,
        uint256 rewardAmount,
        uint8 vaultIndex
    ) public {
        depositAmount = (depositAmount % 1e20) + 1e18;
        rewardAmount = (rewardAmount % 1e20) + 1e18;
        
        address vault = address(_getDeployedVault(vaultIndex));
        address token = _getAsset();
        uint256 depositEpoch = rewardsManager.currentEpoch();
        
        switchActor(0);
        address actor = _getActor();
        
        // Deposit early in epoch
        MockVault(vault).deposit(actor, depositAmount);
        
        // Add rewards
        vm.prank(actor);
        MockERC20(token).approve(address(rewardsManager), rewardAmount);
        rewardsManager_addReward(depositEpoch, vault, token, rewardAmount);
        
        // Warp past epoch end
        uint256 epochData_endTimestamp = rewardsManager.getEpochData(depositEpoch).endTimestamp;
        vm.warp(epochData_endTimestamp + 1);
        
        require(rewardsManager.currentEpoch() > depositEpoch, "Should be past deposit epoch");
        
        // Setup and call tear
        helper_updateClaimParams(depositEpoch, depositEpoch, vaultIndex);
        helper_clearClaimParamsTokens();
        helper_addTokenToClaimParams(token);
        rewardsManager_tear_clamped();
    }

    /// @dev Shortcut for claimBulkTokensOverMultipleEpochs - ensures user has points
    /// Path: userPoints > 0 (reaches lines 727-753)
    function shortcut_claimBulk_withAccumulatedPoints(
        uint256 depositAmount,
        uint256 rewardAmount,
        uint8 vaultIndex,
        uint8 userEntropy
    ) public {
        depositAmount = (depositAmount % 1e20) + 1e18;
        rewardAmount = (rewardAmount % 1e20) + 1e18;
        
        address vault = address(_getDeployedVault(vaultIndex));
        address[] memory actors = _getActors();
        address user = actors[userEntropy % actors.length];
        address token = _getAsset();
        uint256 depositEpoch = rewardsManager.currentEpoch();
        
        // Deposit for user early in epoch
        MockVault(vault).deposit(user, depositAmount);
        
        // Add rewards
        vm.prank(_getActor());
        MockERC20(token).approve(address(rewardsManager), rewardAmount);
        rewardsManager_addReward(depositEpoch, vault, token, rewardAmount);
        
        // Warp past epoch end
        uint256 epochData_endTimestamp = rewardsManager.getEpochData(depositEpoch).endTimestamp;
        vm.warp(epochData_endTimestamp + 1);
        
        require(rewardsManager.currentEpoch() > depositEpoch, "Should be past deposit epoch");
        
        // Call claimBulkTokensOverMultipleEpochs
        address[] memory tokens = new address[](1);
        tokens[0] = token;
        rewardsManager_claimBulkTokensOverMultipleEpochs(depositEpoch, depositEpoch, vault, tokens, user);
    }

    /// @dev Shortcut for claimReward - ensures user has points
    /// Path: userInfo.userEpochTotalPoints > 0 (reaches lines 670-688)
    function shortcut_claimReward_withAccumulatedPoints(
        uint256 depositAmount,
        uint256 rewardAmount,
        uint8 vaultIndex,
        uint8 userEntropy
    ) public {
        depositAmount = (depositAmount % 1e20) + 1e18;
        rewardAmount = (rewardAmount % 1e20) + 1e18;
        
        address vault = address(_getDeployedVault(vaultIndex));
        address[] memory actors = _getActors();
        address user = actors[userEntropy % actors.length];
        address token = _getAsset();
        uint256 depositEpoch = rewardsManager.currentEpoch();
        
        // Deposit for user early in epoch
        MockVault(vault).deposit(user, depositAmount);
        
        // Add rewards
        vm.prank(_getActor());
        MockERC20(token).approve(address(rewardsManager), rewardAmount);
        rewardsManager_addReward(depositEpoch, vault, token, rewardAmount);
        
        // Warp past epoch end
        uint256 epochData_endTimestamp = rewardsManager.getEpochData(depositEpoch).endTimestamp;
        vm.warp(epochData_endTimestamp + 1);
        
        require(rewardsManager.currentEpoch() > depositEpoch, "Should be past deposit epoch");
        
        // Claim reward
        rewardsManager_claimReward(depositEpoch, vault, token, user);
    }

    /// @dev Shortcut for claimRewardEmitting - ensures user has points
    /// Path: userInfo.userEpochTotalPoints > 0 (reaches lines 628-648)
    function shortcut_claimRewardEmitting_withAccumulatedPoints(
        uint256 depositAmount,
        uint256 rewardAmount,
        uint8 vaultIndex,
        uint8 userEntropy
    ) public {
        depositAmount = (depositAmount % 1e20) + 1e18;
        rewardAmount = (rewardAmount % 1e20) + 1e18;
        
        address vault = address(_getDeployedVault(vaultIndex));
        address[] memory actors = _getActors();
        address user = actors[userEntropy % actors.length];
        address token = _getAsset();
        uint256 depositEpoch = rewardsManager.currentEpoch();
        
        // Deposit for user early in epoch
        MockVault(vault).deposit(user, depositAmount);
        
        // Add rewards
        vm.prank(_getActor());
        MockERC20(token).approve(address(rewardsManager), rewardAmount);
        rewardsManager_addReward(depositEpoch, vault, token, rewardAmount);
        
        // Warp past epoch end
        uint256 epochData_endTimestamp = rewardsManager.getEpochData(depositEpoch).endTimestamp;
        vm.warp(epochData_endTimestamp + 1);
        
        require(rewardsManager.currentEpoch() > depositEpoch, "Should be past deposit epoch");
        
        // Claim reward emitting
        rewardsManager_claimRewardEmitting(depositEpoch, vault, token, user);
    }

    /// @dev Shortcut for claimRewardReferenceEmitting - ensures user has points
    /// Path: pointsLeft > 0 (reaches lines 586-607)
    function shortcut_claimRewardReferenceEmitting_withAccumulatedPoints(
        uint256 depositAmount,
        uint256 rewardAmount,
        uint8 vaultIndex,
        uint8 userEntropy
    ) public {
        depositAmount = (depositAmount % 1e20) + 1e18;
        rewardAmount = (rewardAmount % 1e20) + 1e18;
        
        address vault = address(_getDeployedVault(vaultIndex));
        address[] memory actors = _getActors();
        address user = actors[userEntropy % actors.length];
        address token = _getAsset();
        uint256 depositEpoch = rewardsManager.currentEpoch();
        
        // Deposit for user early in epoch
        MockVault(vault).deposit(user, depositAmount);
        
        // Add rewards
        vm.prank(_getActor());
        MockERC20(token).approve(address(rewardsManager), rewardAmount);
        rewardsManager_addReward(depositEpoch, vault, token, rewardAmount);
        
        // Warp past epoch end
        uint256 epochData_endTimestamp = rewardsManager.getEpochData(depositEpoch).endTimestamp;
        vm.warp(epochData_endTimestamp + 1);
        
        require(rewardsManager.currentEpoch() > depositEpoch, "Should be past deposit epoch");
        
        // Claim reward reference emitting
        rewardsManager_claimRewardReferenceEmitting(depositEpoch, vault, token, user);
    }

    /// @dev Shortcut for accrueUser - hits the timeLeftToAccrue == 0 branch
    /// Path: timeLeftToAccrue == 0 && currentBalance > 0 (reaches lines 405-406)
    /// This requires: user has balance, and lastUserAccrueTimestamp >= epochData.endTimestamp
    function shortcut_accrueUser_zeroTimeLeft(
        uint256 depositAmount,
        uint8 vaultIndex,
        uint8 userEntropy
    ) public {
        depositAmount = (depositAmount % 1e20) + 1e18;
        
        address vault = address(_getDeployedVault(vaultIndex));
        address[] memory actors = _getActors();
        address user = actors[userEntropy % actors.length];
        uint256 depositEpoch = rewardsManager.currentEpoch();
        
        // 1. Deposit for user in current epoch (establishes balance)
        MockVault(vault).deposit(user, depositAmount);
        
        // 2. Warp past the deposit epoch end
        uint256 epochData_endTimestamp = rewardsManager.getEpochData(depositEpoch).endTimestamp;
        vm.warp(epochData_endTimestamp + 1);
        require(rewardsManager.currentEpoch() > depositEpoch, "Should be past deposit epoch");
        
        // 3. First call to accrueUser - this will accrue all remaining points
        // and set lastUserAccrueTimestamp to current block.timestamp (which is past epoch end)
        rewardsManager_accrueUser(depositEpoch, vault, user);
        
        // 4. Second call to accrueUser for SAME epoch
        // Now: currentBalance > 0 (from deposit, carried forward)
        // AND: lastUserAccrueTimestamp >= epochData.endTimestamp
        // So: timeLeftToAccrue = 0, hitting lines 405-406
        rewardsManager_accrueUser(depositEpoch, vault, user);
    }

    /// AUTO GENERATED TARGET FUNCTIONS - WARNING: DO NOT DELETE OR MODIFY THIS LINE ///

    /// AUTO GENERATED DYNAMIC DEPLOY SWITCHES ///
}
