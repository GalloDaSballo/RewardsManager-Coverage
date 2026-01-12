# Function: getVaultTimeLeftToAccrue(uint256,address)

**Contract**: [src/RewardsManager.sol/contract_RewardsManager.md]

## Metadata

- **Contract**: RewardsManager
- **Signature**: `getVaultTimeLeftToAccrue(uint256,address)`
- **Visibility**: external
- **Source Range**: 12356:233:45

## Implementation

```solidity
/// @dev see {_getVaultTimeLeftToAccrue}
function getVaultTimeLeftToAccrue(uint256 epochId, address vault) external view returns (uint256) {
    require(epochId <= currentEpoch(), "Cannot see the future");
    return _getVaultTimeLeftToAccrue(epochId, vault);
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

### _getVaultTimeLeftToAccrue(uint256,address)

- **Kind**: internal
- **Source**: 13025:863:45
- **Link**: `src/RewardsManager.sol:RewardsManager:_getVaultTimeLeftToAccrue(uint256,address)`

```solidity
/// @dev Given an epoch and a vault, return the time left to accrue
///  @notice Will return between 0 and `SECONDS_PER_EPOCH` for any epoch <= currentEpoch()
///  @notice Will return a nonsense value if you query for an epoch in the future 
///  @param epochId - Which epoch to query for
///  @param vault - Which vault to query for
///  @return uint256 - Time left to accrue for a given vault within an epoch
function _getVaultTimeLeftToAccrue(uint256 epochId, address vault) internal view returns (uint256) {
    uint256 lastAccrueTime = lastAccruedTimestamp[epochId][vault];
    Epoch memory epochData = getEpochData(epochId);
    if (lastAccrueTime >= epochData.endTimestamp) {
        return 0;
    }
    uint256 maxTime = _min(block.timestamp, epochData.endTimestamp);
    if (lastAccrueTime == 0) {
        unchecked {
            return maxTime - epochData.startTimestamp;
        }
    }
    unchecked {
        return _min(maxTime - lastAccrueTime, SECONDS_PER_EPOCH);
    }
}
```

### getEpochData(uint256)

- **Kind**: internal
- **Source**: 6949:279:45
- **Link**: `src/RewardsManager.sol:RewardsManager:getEpochData(uint256)`

```solidity
/// @dev Returns the start and end times for the Epoch
///  @param epochId - The epochId you want info of
///  @return Epoch - Epoch struct with the start and end time of the epoch in matter
function getEpochData(uint256 epochId) public view returns (Epoch memory) {
    unchecked {
        uint256 start = DEPLOY_TIME + (SECONDS_PER_EPOCH * (epochId - 1));
        uint256 end = start + SECONDS_PER_EPOCH;
        return Epoch(start, end);
    }
}
```

### _min(uint256,uint256)

- **Kind**: internal
- **Source**: 41624:105:45
- **Link**: `src/RewardsManager.sol:RewardsManager:_min(uint256,uint256)`

```solidity
/// @dev Math utility to obtain the minimum out of two numbers
///  @param a - not b
///  @param b - not a
///  @return uint256 - Minimum number out of two inputs
function _min(uint256 a, uint256 b) internal pure returns (uint256) {
    return (a < b) ? a : b;
}
```

## State Variable Reads

- **DEPLOY_TIME** (`uint256`)
- **SECONDS_PER_EPOCH** (`uint256`)
- **lastAccruedTimestamp** (`mapping(uint256 => mapping(address => uint256))`)

## Call Tree

```
┌─ [0] ⚙️ FUNCTION: RewardsManager.getVaultTimeLeftToAccrue(uint256,address) (NodeID: 0)
    💬 Args: [no args]
    👁️  Def: external
  ├─ [1] ⚙️ FUNCTION: RewardsManager.currentEpoch() (NodeID: 1)
  │   💬 Args: [no args]
  │   👁️  Def: public
  └─ [1] ⚙️ FUNCTION: RewardsManager._getVaultTimeLeftToAccrue(uint256,address) (NodeID: 2)
      💬 Args: [epochId, vault]
      👁️  Def: internal
    ├─ [2] ⚙️ FUNCTION: RewardsManager.getEpochData(uint256) (NodeID: 3)
    │   💬 Args: [epochId]
    │   👁️  Def: public
    ├─ [2] ⚙️ FUNCTION: RewardsManager._min(uint256,uint256) (NodeID: 4)
    │   💬 Args: [block.timestamp, epochData.endTimestamp]
    │   👁️  Def: internal
    └─ [2] ⚙️ FUNCTION: RewardsManager._min(uint256,uint256) (NodeID: 5)
        💬 Args: [maxTime - lastAccrueTime, SECONDS_PER_EPOCH]
        👁️  Def: internal
```

## Documentation

### Function Documentation

@dev see {_getVaultTimeLeftToAccrue}
