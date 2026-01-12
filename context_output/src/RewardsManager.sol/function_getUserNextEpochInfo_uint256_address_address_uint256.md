# Function: getUserNextEpochInfo(uint256,address,address,uint256)

**Contract**: [src/RewardsManager.sol/contract_RewardsManager.md]

## Metadata

- **Contract**: RewardsManager
- **Signature**: `getUserNextEpochInfo(uint256,address,address,uint256)`
- **Visibility**: external
- **Source Range**: 43777:296:45

## Implementation

```solidity
/// @dev See `_getUserNextEpochInfo`
function getUserNextEpochInfo(uint256 epochId, address vault, address user, uint256 prevEpochBalance) external view returns (UserInfo memory info) {
    require(epochId < currentEpoch(), "only ended epochs");
    return _getUserNextEpochInfo(epochId, vault, user, prevEpochBalance);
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

### _getUserNextEpochInfo(uint256,address,address,uint256)

- **Kind**: internal
- **Source**: 44710:2076:45
- **Link**: `src/RewardsManager.sol:RewardsManager:_getUserNextEpochInfo(uint256,address,address,uint256)`

```solidity
/// @dev Return the userEpochInfo for the given epochId, vault, user
///  @notice Requires `prevEpochBalance` to allow optimized claims
///      If an accrual happened during `epochId` it will read data from storage (expensive)
///      If no accrual happened (optimistic case), it will use `prevEpochBalance` to compute the rest of the values
///  @param epochId - epoch for which to get info
///  @param vault - address that indexes the info
///  @param user - address for which to get the info of
///  @param prevEpochBalance - previous known balance, to save gas
///  @return info - see {UserInfo}
function _getUserNextEpochInfo(uint256 epochId, address vault, address user, uint256 prevEpochBalance) internal view returns (UserInfo memory info) {
    uint256 lastBalanceChangeTime = lastUserAccrueTimestamp[epochId][vault][user];
    if (lastBalanceChangeTime == 0) {
        info.timeLeftToAccrue = SECONDS_PER_EPOCH;
    } else {
        Epoch memory epochData = getEpochData(epochId);
        if (lastBalanceChangeTime >= epochData.endTimestamp) {} else {
            unchecked {
                info.timeLeftToAccrue = _min(epochData.endTimestamp - lastBalanceChangeTime, SECONDS_PER_EPOCH);
            }
        }
    }
    if (lastBalanceChangeTime == 0) {
        info.balance = prevEpochBalance;
    } else {
        info.balance = shares[epochId][vault][user];
    }
    if (lastBalanceChangeTime == 0) {
        unchecked {
            info.userEpochTotalPoints = info.balance * info.timeLeftToAccrue;
        }
    } else {
        info.pointsInStorage = points[epochId][vault][user];
        unchecked {
            info.userEpochTotalPoints = info.pointsInStorage + (info.balance * info.timeLeftToAccrue);
        }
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
- **shares** (`mapping(uint256 => mapping(address => mapping(address => uint256)))`)
- **points** (`mapping(uint256 => mapping(address => mapping(address => uint256)))`)

## Call Tree

```
┌─ [0] ⚙️ FUNCTION: RewardsManager.getUserNextEpochInfo(uint256,address,address,uint256) (NodeID: 0)
    💬 Args: [no args]
    👁️  Def: external
  ├─ [1] ⚙️ FUNCTION: RewardsManager.currentEpoch() (NodeID: 1)
  │   💬 Args: [no args]
  │   👁️  Def: public
  └─ [1] ⚙️ FUNCTION: RewardsManager._getUserNextEpochInfo(uint256,address,address,uint256) (NodeID: 2)
      💬 Args: [epochId, vault, user, prevEpochBalance]
      👁️  Def: internal
    ├─ [2] ⚙️ FUNCTION: RewardsManager.getEpochData(uint256) (NodeID: 3)
    │   💬 Args: [epochId]
    │   👁️  Def: public
    └─ [2] ⚙️ FUNCTION: RewardsManager._min(uint256,uint256) (NodeID: 4)
        💬 Args: [epochData.endTimestamp - lastBalanceChangeTime, SECONDS_PER_EPOCH]
        👁️  Def: internal
```

## Documentation

### Function Documentation

@dev See `_getUserNextEpochInfo`
