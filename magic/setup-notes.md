# Setup.sol Implementation Notes

## Architecture Summary

**Pattern:** Passive accounting system with singleton RewardsManager and dynamic MockVault deployments.

**Complexity Level:** Moderate

## What Was Implemented

### Core Contracts
- **RewardsManager**: Singleton deployment - tracks balances when vaults call `notifyTransfer()`
- **MockVault**: Custom mock defined in Setup.sol - wraps `notifyTransfer()` calls so `msg.sender` is the vault address

### Multi-Instance Deployments
- `deployedVaults` array stores all MockVault instances
- Initial vault deployed in `setup()`
- Additional vaults can be deployed via `helper_deployVault()`

### Actors
- 2 actors total: `address(this)` (default) + `address(0x10000)` (additional)
- No private key needed (no permit functionality in RewardsManager)

### Tokens
- Standard ERC20 via AssetManager's `_newAsset(18)`
- Actors have `type(uint88).max` token balance
- RewardsManager approved for token transfers (for `addReward` calls)

### Struct Parameters
- `optimizedClaimParams` storage variable for `reap()` and `tear()` functions
- Helper functions to build the struct incrementally (avoiding fuzzer struggles with `address[]` params)

## Helper Functions Implemented

| Function | Purpose |
|----------|---------|
| `helper_deployVault()` | Deploy new MockVault instance |
| `helper_warpToNextEpoch()` | Warp forward by `SECONDS_PER_EPOCH` (604800s) |
| `helper_warpForward(uint256)` | Warp forward by bounded amount (max 10 epochs) |
| `helper_updateClaimParams(uint256, uint256, uint8)` | Set epoch range and vault for claim params |
| `helper_addTokenToClaimParams(address)` | Add token to claim params array |
| `helper_clearClaimParamsTokens()` | Reset claim params tokens array |

## Internal Getters

| Function | Returns |
|----------|---------|
| `_getDeployedVault(uint8)` | MockVault at modulo'd index |
| `_getDeployedVaultsCount()` | Number of deployed vaults |
| `_getOptimizedClaimParams()` | Current OptimizedClaimParams struct |

## Time Sensitivity

RewardsManager is heavily time-dependent:
- `DEPLOY_TIME` is immutable, set at construction
- Epochs are 604800 seconds (1 week)
- Points accrue as `balance * time`
- Claims only allowed for past epochs

Setup includes `vm.warp(block.timestamp + 1)` to ensure consistent starting point.

## What Is NOT Tested

1. **Fee-on-transfer tokens** - `addBulkRewards` explicitly rejects them
2. **Self-emitting vaults** - would require vault that is also ERC20
3. **Very long epoch chains (100+ epochs)** - gas limits make impractical

## MockVault Contract

Simple wrapper that calls `rewardsManager.notifyTransfer()`:
- `deposit(user, amount)` - from=address(0), to=user
- `withdraw(user, amount)` - from=user, to=address(0)  
- `transfer(from, to, amount)` - standard transfer

This ensures `msg.sender` in RewardsManager is the vault address, not the test contract.

## Validation

- `forge build`: Compiles successfully
- `forge test --match-contract CryticToFoundry -vvv`: Passes without reverts
