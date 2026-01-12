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

    /// AUTO GENERATED TARGET FUNCTIONS - WARNING: DO NOT DELETE OR MODIFY THIS LINE ///

    /// AUTO GENERATED DYNAMIC DEPLOY SWITCHES ///
}
