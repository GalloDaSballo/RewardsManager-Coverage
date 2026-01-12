# Function: getBalanceAtEpoch(uint256,address,address)

**Contract**: [src/RewardsManager.sol/contract_RewardsManager.md]

## Metadata

- **Contract**: RewardsManager
- **Signature**: `getBalanceAtEpoch(uint256,address,address)`
- **Visibility**: external
- **Source Range**: 20816:244:45

## Implementation

```solidity
/// @dev See `_getBalanceAtEpoch`
function getBalanceAtEpoch(uint256 epochId, address vault, address user) external view returns (uint256, bool) {
    require(epochId <= currentEpoch(), "Cannot see the future");
    return _getBalanceAtEpoch(epochId, vault, user);
}
```

## Related Implementations

### currentEpoch()

- **Kind**: internal
- **Source**: 6575:167:45
- **Link**: `src/RewardsManager.sol:RewardsManager:currentEpoch()`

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

### _getBalanceAtEpoch(uint256,address,address)

- **Kind**: internal
- **Source**: 21690:1910:45
- **Link**: `src/RewardsManager.sol:RewardsManager:_getBalanceAtEpoch(uint256,address,address)`

```solidity
/// @dev Figures out and returns the balance of a user for a vault at a specific epoch
///  @return uint256 - balance
///  @return bool - should update, whether the accrue function should update the balance for the inputted epochId
///  @notice we return whether to update because the function has to figure that out
///  comparing the storage value after the return value is a waste of a SLOAD
///  @param epochId - id of epoch at which time you want to know the balance of
///  @param vault - vault for which you are checking the balance of
///  @param user - address you want the balance of
function _getBalanceAtEpoch(uint256 epochId, address vault, address user) internal view returns (uint256, bool) {
    if (lastUserAccrueTimestamp[epochId][vault][user] != 0) {
        return (shares[epochId][vault][user], false);
    }
    if (epochId == 1) {
        return (0, false);
    }
    uint256 lastBalanceChangeEpoch = 0;
    for (uint256 i = epochId - 1; i > 0; ) {
        if (lastUserAccrueTimestamp[i][vault][user] != 0) {
            lastBalanceChangeEpoch = i;
            break;
        }
        unchecked {
            --i;
        }
    }
    if (lastBalanceChangeEpoch == 0) {
        return (0, false);
    }
    uint256 lastKnownBalance = shares[lastBalanceChangeEpoch][vault][user];
    return (lastKnownBalance, true);
}
```

## State Variable Reads

- **DEPLOY_TIME** (`uint256`)
- **SECONDS_PER_EPOCH** (`uint256`)
- **lastUserAccrueTimestamp** (`mapping(uint256 => mapping(address => mapping(address => uint256)))`)
- **shares** (`mapping(uint256 => mapping(address => mapping(address => uint256)))`)

## Call Tree

```
┌─ [0] ⚙️ FUNCTION: RewardsManager.getBalanceAtEpoch(uint256,address,address) (NodeID: 0)
    💬 Args: [no args]
    👁️  Def: external
  ├─ [1] ⚙️ FUNCTION: RewardsManager.currentEpoch() (NodeID: 1)
  │   💬 Args: [no args]
  │   👁️  Def: public
  └─ [1] ⚙️ FUNCTION: RewardsManager._getBalanceAtEpoch(uint256,address,address) (NodeID: 2)
      💬 Args: [epochId, vault, user]
      👁️  Def: internal
```

## Documentation

### Function Documentation

@dev See `_getBalanceAtEpoch`
