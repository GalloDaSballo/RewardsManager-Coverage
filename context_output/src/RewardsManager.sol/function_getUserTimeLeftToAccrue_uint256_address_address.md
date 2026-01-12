# Function: getUserTimeLeftToAccrue(uint256,address,address)

**Contract**: [src/RewardsManager.sol/contract_RewardsManager.md]

## Metadata

- **Contract**: RewardsManager
- **Signature**: `getUserTimeLeftToAccrue(uint256,address,address)`
- **Visibility**: public
- **Source Range**: 18575:252:45

## Implementation

```solidity
/// @dev see `_getUserTimeLeftToAccrue`
function getUserTimeLeftToAccrue(uint256 epochId, address vault, address user) public view returns (uint256) {
    require(epochId <= currentEpoch(), "Cannot see the future");
    return _getUserTimeLeftToAccrue(epochId, vault, user);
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

### _getUserTimeLeftToAccrue(uint256,address,address)

- **Kind**: internal
- **Source**: 19455:1317:45
- **Link**: `src/RewardsManager.sol:RewardsManager:_getUserTimeLeftToAccrue(uint256,address,address)`

```solidity
/// @dev Figures out the last time the given user was accrued at the epoch for the vault
///  @return uint256 - Last time the user was accrued for a given vault and epoch
///  @notice Invariant -> Never changed means full duration
///  @notice Will return between 0 and `SECONDS_PER_EPOCH` for any epochId <= currentEpoch()
///  @notice Will return a nonsense value if you query for an epoch in the future 
///  @param epochId - id of epoch for which you want to know the time left for point accrual
///  @param vault - vault you want the info for
///  @param user - address you want the info for
function _getUserTimeLeftToAccrue(uint256 epochId, address vault, address user) internal view returns (uint256) {
    uint256 lastBalanceChangeTime = lastUserAccrueTimestamp[epochId][vault][user];
    Epoch memory epochData = getEpochData(epochId);
    if (lastBalanceChangeTime >= epochData.endTimestamp) {
        return 0;
    }
    uint256 maxTime = _min(block.timestamp, epochData.endTimestamp);
    if (lastBalanceChangeTime == 0) {
        unchecked {
            return maxTime - epochData.startTimestamp;
        }
    }
    unchecked {
        return _min(maxTime - lastBalanceChangeTime, SECONDS_PER_EPOCH);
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
- **lastUserAccrueTimestamp** (`mapping(uint256 => mapping(address => mapping(address => uint256)))`)

## Call Tree

```
┌─ [0] ⚙️ FUNCTION: RewardsManager.getUserTimeLeftToAccrue(uint256,address,address) (NodeID: 0)
    💬 Args: [no args]
    👁️  Def: public
  ├─ [1] ⚙️ FUNCTION: RewardsManager.currentEpoch() (NodeID: 1)
  │   💬 Args: [no args]
  │   👁️  Def: public
  └─ [1] ⚙️ FUNCTION: RewardsManager._getUserTimeLeftToAccrue(uint256,address,address) (NodeID: 2)
      💬 Args: [epochId, vault, user]
      👁️  Def: internal
    ├─ [2] ⚙️ FUNCTION: RewardsManager.getEpochData(uint256) (NodeID: 3)
    │   💬 Args: [epochId]
    │   👁️  Def: public
    ├─ [2] ⚙️ FUNCTION: RewardsManager._min(uint256,uint256) (NodeID: 4)
    │   💬 Args: [block.timestamp, epochData.endTimestamp]
    │   👁️  Def: internal
    └─ [2] ⚙️ FUNCTION: RewardsManager._min(uint256,uint256) (NodeID: 5)
        💬 Args: [maxTime - lastBalanceChangeTime, SECONDS_PER_EPOCH]
        👁️  Def: internal
```

## Documentation

### Function Documentation

@dev see `_getUserTimeLeftToAccrue`
