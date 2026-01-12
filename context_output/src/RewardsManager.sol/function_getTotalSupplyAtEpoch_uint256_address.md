# Function: getTotalSupplyAtEpoch(uint256,address)

**Contract**: [src/RewardsManager.sol/contract_RewardsManager.md]

## Metadata

- **Contract**: RewardsManager
- **Signature**: `getTotalSupplyAtEpoch(uint256,address)`
- **Visibility**: external
- **Source Range**: 13936:232:45

## Implementation

```solidity
/// @dev see {_getTotalSupplyAtEpoch}
function getTotalSupplyAtEpoch(uint256 epochId, address vault) external view returns (uint256, bool) {
    require(epochId <= currentEpoch(), "Cannot see the future");
    return _getTotalSupplyAtEpoch(epochId, vault);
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

### _getTotalSupplyAtEpoch(uint256,address)

- **Kind**: internal
- **Source**: 14744:1637:45
- **Link**: `src/RewardsManager.sol:RewardsManager:_getTotalSupplyAtEpoch(uint256,address)`

```solidity
/// @dev Given and epoch and a vault, returns the appropiate totalSupply for this vault and whether
///  the totalSupply should be updated
///  @notice we return whether to update because the function has to figure that out
///  comparing the storage value after the return value is a waste of a SLOAD
///  @param epochId - Which epoch to query for
///  @param vault - Which vault to query for
///  @return uint256 totalSupply at epochId
///  @return bool shouldUpdate, should we update the totalSupply[epochId][vault] (as we had to look it up)
function _getTotalSupplyAtEpoch(uint256 epochId, address vault) internal view returns (uint256, bool) {
    if (lastAccruedTimestamp[epochId][vault] != 0) {
        return (totalSupply[epochId][vault], false);
    }
    if (epochId == 1) {
        return (0, false);
    }
    uint256 lastAccrueEpoch = 0;
    for (uint256 i = epochId - 1; i > 0; ) {
        if (lastAccruedTimestamp[i][vault] != 0) {
            lastAccrueEpoch = i;
            break;
        }
        unchecked {
            --i;
        }
    }
    if (lastAccrueEpoch == 0) {
        return (0, false);
    }
    uint256 lastKnownTotalSupply = totalSupply[lastAccrueEpoch][vault];
    if (lastKnownTotalSupply == 0) {
        return (0, false);
    }
    return (lastKnownTotalSupply, true);
}
```

## State Variable Reads

- **DEPLOY_TIME** (`uint256`)
- **SECONDS_PER_EPOCH** (`uint256`)
- **lastAccruedTimestamp** (`mapping(uint256 => mapping(address => uint256))`)
- **totalSupply** (`mapping(uint256 => mapping(address => uint256))`)

## Call Tree

```
┌─ [0] ⚙️ FUNCTION: RewardsManager.getTotalSupplyAtEpoch(uint256,address) (NodeID: 0)
    💬 Args: [no args]
    👁️  Def: external
  ├─ [1] ⚙️ FUNCTION: RewardsManager.currentEpoch() (NodeID: 1)
  │   💬 Args: [no args]
  │   👁️  Def: public
  └─ [1] ⚙️ FUNCTION: RewardsManager._getTotalSupplyAtEpoch(uint256,address) (NodeID: 2)
      💬 Args: [epochId, vault]
      👁️  Def: internal
```

## Documentation

### Function Documentation

@dev see {_getTotalSupplyAtEpoch}
