# Function: currentEpoch()

**Contract**: [src/RewardsManager.sol/contract_RewardsManager.md]

## Metadata

- **Contract**: RewardsManager
- **Signature**: `currentEpoch()`
- **Visibility**: public
- **Source Range**: 6575:167:45

## Implementation

```solidity
/// @dev Returns the current epoch
///  @notice The first epoch is 1 as 0 is used as a null value flag in the contract
///  @return uint256 - Current epoch
function currentEpoch() public view returns (uint256) {
    unchecked {
        return ((block.timestamp - DEPLOY_TIME) / SECONDS_PER_EPOCH) + 1;
    }
}
```

## State Variable Reads

- **DEPLOY_TIME** (`uint256`)
- **SECONDS_PER_EPOCH** (`uint256`)

## Call Tree

```
┌─ [0] ⚙️ FUNCTION: RewardsManager.currentEpoch() (NodeID: 0)
    💬 Args: [no args]
    👁️  Def: public
```

## Documentation

### Function Documentation

@dev Returns the current epoch
 @notice The first epoch is 1 as 0 is used as a null value flag in the contract
 @return uint256 - Current epoch
