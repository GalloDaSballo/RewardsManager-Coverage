// SPDX-License-Identifier: GPL-2.0
pragma solidity ^0.8.0;

import {FoundryAsserts} from "@chimera/FoundryAsserts.sol";

import "forge-std/console2.sol";

import {Test} from "forge-std/Test.sol";
import {TargetFunctions} from "./TargetFunctions.sol";
import {MockVault} from "./Setup.sol";

// forge test --match-contract CryticToFoundry -vv
contract CryticToFoundry is Test, TargetFunctions, FoundryAsserts {
    function setUp() public {
        setup();

        targetContract(address(this));
    }

    // forge test --match-test test_crytic -vvv
    function test_crytic() public {
        // TODO: add failing property tests here for debugging
    }

    // === Test: accrueUser === //
    // @notice Tests that accrueUser can be called after a user deposits via notifyTransfer
    function test_accrueUser() public {
        // First need a deposit to have something to accrue
        // Use the MockVault to call notifyTransfer with vault as msg.sender
        MockVault vault = _getDeployedVault(0);
        address user = _getActor();
        
        // Simulate deposit for user via MockVault
        vault.deposit(user, 1e18);
        
        // Now accrue the user for the current epoch
        uint256 epochId = rewardsManager.currentEpoch();
        rewardsManager_accrueUser(epochId, address(vault), user);
    }

    // === Test: accrueVault === //
    // @notice Tests that accrueVault can be called after deposits occur
    function test_accrueVault() public {
        // First need a deposit to have supply to accrue
        MockVault vault = _getDeployedVault(0);
        address user = _getActor();
        
        // Simulate deposit for user via MockVault
        vault.deposit(user, 1e18);
        
        // Now accrue the vault for the current epoch
        uint256 epochId = rewardsManager.currentEpoch();
        rewardsManager_accrueVault(epochId, address(vault));
    }

    // === Test: addReward === //
    // @notice Tests that addReward can be called to add rewards for current/future epoch
    function test_addReward() public {
        MockVault vault = _getDeployedVault(0);
        address token = _getAsset();
        uint256 epochId = rewardsManager.currentEpoch();
        uint256 amount = 1e18;
        
        // Call addReward - actor has tokens and approval from setup
        rewardsManager_addReward(epochId, address(vault), token, amount);
    }

    // === Test: addBulkRewards === //
    // @notice Tests that addBulkRewards can be called to add rewards over multiple epochs
    function test_addBulkRewards() public {
        MockVault vault = _getDeployedVault(0);
        address token = _getAsset();
        uint256 epochStart = rewardsManager.currentEpoch();
        uint256 epochEnd = epochStart + 2; // 3 epochs
        
        // Create amounts array
        uint256[] memory amounts = new uint256[](3);
        amounts[0] = 1e18;
        amounts[1] = 2e18;
        amounts[2] = 3e18;
        
        // Call addBulkRewards - actor has tokens and approval from setup
        rewardsManager_addBulkRewards(epochStart, epochEnd, address(vault), token, amounts);
    }

    // === Test: addBulkRewardsLinearly === //
    // @notice Tests that addBulkRewardsLinearly can distribute rewards evenly
    function test_addBulkRewardsLinearly() public {
        MockVault vault = _getDeployedVault(0);
        address token = _getAsset();
        uint256 epochStart = rewardsManager.currentEpoch();
        uint256 epochEnd = epochStart + 2; // 3 epochs
        uint256 total = 3e18; // divisible by 3
        
        // Call addBulkRewardsLinearly
        rewardsManager_addBulkRewardsLinearly(epochStart, epochEnd, address(vault), token, total);
    }

    // === Test: notifyTransfer (deposit) === //
    // @notice Tests that notifyTransfer works for deposits via MockVault
    function test_notifyTransfer() public {
        MockVault vault = _getDeployedVault(0);
        address user = _getActor();
        
        // Simulate deposit (from = address(0), to = user)
        vault.deposit(user, 1e18);
        
        // Verify shares were recorded
        uint256 epochId = rewardsManager.currentEpoch();
        uint256 shares = rewardsManager.shares(epochId, address(vault), user);
        assertGt(shares, 0, "Shares should be recorded after deposit");
    }

    // === Test: claimReward === //
    // @notice Tests that claimReward works for claiming rewards after epoch ends
    function test_claimReward() public {
        MockVault vault = _getDeployedVault(0);
        address token = _getAsset();
        address user = _getActor();
        uint256 depositAmount = 1e18;
        uint256 rewardAmount = 10e18;
        
        // Step 1: Deposit for user in current epoch
        vault.deposit(user, depositAmount);
        
        // Step 2: Add rewards for current epoch
        uint256 epochId = rewardsManager.currentEpoch();
        rewardsManager_addReward(epochId, address(vault), token, rewardAmount);
        
        // Step 3: Warp to next epoch so we can claim
        helper_warpToNextEpoch();
        
        // Step 4: Claim reward for the ended epoch
        rewardsManager_claimReward(epochId, address(vault), token, user);
    }

    // === Test: claimRewardEmitting === //
    // @notice Tests that claimRewardEmitting works (for non-self-emitting vaults)
    function test_claimRewardEmitting() public {
        MockVault vault = _getDeployedVault(0);
        address token = _getAsset();
        address user = _getActor();
        uint256 depositAmount = 1e18;
        uint256 rewardAmount = 10e18;
        
        // Step 1: Deposit for user in current epoch
        vault.deposit(user, depositAmount);
        
        // Step 2: Add rewards for current epoch
        uint256 epochId = rewardsManager.currentEpoch();
        rewardsManager_addReward(epochId, address(vault), token, rewardAmount);
        
        // Step 3: Warp to next epoch so we can claim
        helper_warpToNextEpoch();
        
        // Step 4: Claim reward emitting for the ended epoch
        rewardsManager_claimRewardEmitting(epochId, address(vault), token, user);
    }

    // === Test: claimRewardReferenceEmitting === //
    // @notice Tests that claimRewardReferenceEmitting works (reference/storage-heavy version)
    function test_claimRewardReferenceEmitting() public {
        MockVault vault = _getDeployedVault(0);
        address token = _getAsset();
        address user = _getActor();
        uint256 depositAmount = 1e18;
        uint256 rewardAmount = 10e18;
        
        // Step 1: Deposit for user in current epoch
        vault.deposit(user, depositAmount);
        
        // Step 2: Add rewards for current epoch
        uint256 epochId = rewardsManager.currentEpoch();
        rewardsManager_addReward(epochId, address(vault), token, rewardAmount);
        
        // Step 3: Warp to next epoch so we can claim
        helper_warpToNextEpoch();
        
        // Step 4: Claim reward reference emitting for the ended epoch
        rewardsManager_claimRewardReferenceEmitting(epochId, address(vault), token, user);
    }

    // === Test: claimRewards (bulk) === //
    // @notice Tests that claimRewards works for bulk claiming
    function test_claimRewards() public {
        MockVault vault = _getDeployedVault(0);
        address token = _getAsset();
        address user = _getActor();
        uint256 depositAmount = 1e18;
        uint256 rewardAmount = 10e18;
        
        // Step 1: Deposit for user in current epoch
        vault.deposit(user, depositAmount);
        
        // Step 2: Add rewards for current epoch
        uint256 epochId = rewardsManager.currentEpoch();
        rewardsManager_addReward(epochId, address(vault), token, rewardAmount);
        
        // Step 3: Warp to next epoch so we can claim
        helper_warpToNextEpoch();
        
        // Step 4: Build arrays for bulk claim
        uint256[] memory epochs = new uint256[](1);
        epochs[0] = epochId;
        
        address[] memory vaults = new address[](1);
        vaults[0] = address(vault);
        
        address[] memory tokens = new address[](1);
        tokens[0] = token;
        
        address[] memory users = new address[](1);
        users[0] = user;
        
        // Step 5: Claim rewards in bulk
        rewardsManager_claimRewards(epochs, vaults, tokens, users);
    }

    // === Test: claimBulkTokensOverMultipleEpochs === //
    // @notice Tests bulk claim of multiple tokens over multiple epochs
    function test_claimBulkTokensOverMultipleEpochs() public {
        MockVault vault = _getDeployedVault(0);
        address token = _getAsset();
        address user = _getActor();
        uint256 depositAmount = 1e18;
        uint256 rewardAmount = 10e18;
        
        // Step 1: Deposit for user in current epoch
        uint256 epochStart = rewardsManager.currentEpoch();
        vault.deposit(user, depositAmount);
        
        // Step 2: Add rewards for current epoch
        rewardsManager_addReward(epochStart, address(vault), token, rewardAmount);
        
        // Step 3: Warp to next epoch, add rewards, deposit again
        helper_warpToNextEpoch();
        uint256 epochEnd = rewardsManager.currentEpoch();
        rewardsManager_addReward(epochEnd, address(vault), token, rewardAmount);
        
        // Step 4: Warp again so both epochs are claimable
        helper_warpToNextEpoch();
        
        // Step 5: Build tokens array
        address[] memory tokens = new address[](1);
        tokens[0] = token;
        
        // Step 6: Claim bulk tokens over multiple epochs
        rewardsManager_claimBulkTokensOverMultipleEpochs(epochStart, epochEnd, address(vault), tokens, user);
    }

    // === Test: reap === //
    // @notice Tests the optimized bulk claim function
    function test_reap() public {
        MockVault vault = _getDeployedVault(0);
        address token = _getAsset();
        address user = _getActor();
        uint256 depositAmount = 1e18;
        uint256 rewardAmount = 10e18;
        
        // Step 1: Deposit for user in current epoch
        uint256 epochStart = rewardsManager.currentEpoch();
        vault.deposit(user, depositAmount);
        
        // Step 2: Add rewards for current epoch
        rewardsManager_addReward(epochStart, address(vault), token, rewardAmount);
        
        // Step 3: Warp to next epoch so epoch is claimable
        helper_warpToNextEpoch();
        
        // Step 4: Setup claim params using helpers
        helper_updateClaimParams(epochStart, epochStart, 0);
        helper_addTokenToClaimParams(token);
        
        // Step 5: Call reap - note: reap uses msg.sender as user, so we need to switch actor
        switchActor(0); // Switch to actor that has the deposit
        rewardsManager_reap(_getOptimizedClaimParams());
    }

    // === Test: tear === //
    // @notice Tests the optimized bulk claim function for self-emitting vaults
    function test_tear() public {
        MockVault vault = _getDeployedVault(0);
        address token = _getAsset();
        address user = _getActor();
        uint256 depositAmount = 1e18;
        uint256 rewardAmount = 10e18;
        
        // Step 1: Deposit for user in current epoch
        uint256 epochStart = rewardsManager.currentEpoch();
        vault.deposit(user, depositAmount);
        
        // Step 2: Add rewards for current epoch
        rewardsManager_addReward(epochStart, address(vault), token, rewardAmount);
        
        // Step 3: Warp to next epoch so epoch is claimable
        helper_warpToNextEpoch();
        
        // Step 4: Setup claim params using helpers
        helper_updateClaimParams(epochStart, epochStart, 0);
        helper_addTokenToClaimParams(token);
        
        // Step 5: Call tear - note: tear uses msg.sender as user, so we need to switch actor
        switchActor(0); // Switch to actor that has the deposit
        rewardsManager_tear(_getOptimizedClaimParams());
    }

    // ============================================
    // COVERAGE FIX HANDLER TESTS - Phase 3
    // Verify the coverage fix handlers work correctly
    // ============================================

    // === Test: covfix_reap_withPoints === //
    // @notice Tests that covfix_reap_withPoints successfully claims rewards
    function test_covfix_reap_withPoints() public {
        // This should exercise the full reap claim logic (lines 1154-1186)
        covfix_reap_withPoints(1e18, 10e18, 0);
    }

    // === Test: covfix_tear_withPoints === //
    // @notice Tests that covfix_tear_withPoints successfully claims rewards
    function test_covfix_tear_withPoints() public {
        // This should exercise the full tear claim logic (lines 1267-1296)
        covfix_tear_withPoints(1e18, 10e18, 0);
    }

    // === Test: covfix_claimBulk_withPoints === //
    // @notice Tests that covfix_claimBulk_withPoints successfully claims rewards
    function test_covfix_claimBulk_withPoints() public {
        // This should exercise the claimBulkTokensOverMultipleEpochs logic (lines 727-753)
        covfix_claimBulk_withPoints(1e18, 10e18, 0, 0);
    }

    // === Test: covfix_claimReward_withPoints === //
    // @notice Tests that covfix_claimReward_withPoints successfully claims rewards
    function test_covfix_claimReward_withPoints() public {
        // This should exercise claimReward logic (lines 670-688)
        covfix_claimReward_withPoints(1e18, 10e18, 0, 0);
    }

    // === Test: covfix_claimRewardEmitting_withPoints === //
    // @notice Tests that covfix_claimRewardEmitting_withPoints successfully claims rewards
    function test_covfix_claimRewardEmitting_withPoints() public {
        // This should exercise claimRewardEmitting logic (lines 628-648)
        covfix_claimRewardEmitting_withPoints(1e18, 10e18, 0, 0);
    }

    // === Test: covfix_claimRewardReferenceEmitting_withPoints === //
    // @notice Tests that covfix_claimRewardReferenceEmitting_withPoints successfully claims rewards
    function test_covfix_claimRewardReferenceEmitting_withPoints() public {
        // This should exercise claimRewardReferenceEmitting logic (lines 586-607)
        covfix_claimRewardReferenceEmitting_withPoints(1e18, 10e18, 0, 0);
    }

    // === Test: covfix_accrueUser_zeroTimeLeft === //
    // @notice Tests that covfix_accrueUser_zeroTimeLeft hits the timeLeftToAccrue == 0 branch
    function test_covfix_accrueUser_zeroTimeLeft() public {
        // This should exercise accrueUser lines 405-406
        covfix_accrueUser_zeroTimeLeft(1e18, 0, 0);
    }

    // === Test: covfix_accrueUser_zeroTimeLeft_v2 === //
    // @notice Alternative test for accrueUser timeLeftToAccrue == 0 branch
    function test_covfix_accrueUser_zeroTimeLeft_v2() public {
        // Alternative approach to hitting lines 405-406
        covfix_accrueUser_zeroTimeLeft_v2(1e18, 0, 0);
    }
}