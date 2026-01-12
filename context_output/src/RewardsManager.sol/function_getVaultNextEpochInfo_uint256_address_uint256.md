# Function: getVaultNextEpochInfo(uint256,address,uint256)

**Contract**: [src/RewardsManager.sol/contract_RewardsManager.md]

## Metadata

- **Contract**: RewardsManager
- **Signature**: `getVaultNextEpochInfo(uint256,address,uint256)`
- **Visibility**: external
- **Source Range**: 47509:287:45

## Implementation

```solidity
/// @dev See `_getVaultNextEpochInfo`
function getVaultNextEpochInfo(uint256 epochId, address vault, uint256 prevEpochTotalSupply) external view returns (VaultInfo memory info) {
    require(epochId < currentEpoch(), "only ended epochs");
    return _getVaultNextEpochInfo(epochId, vault, prevEpochTotalSupply);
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

### _getVaultNextEpochInfo(uint256,address,uint256)

- **Kind**: internal
- **Source**: 48419:1898:45
- **Link**: `src/RewardsManager.sol:RewardsManager:_getVaultNextEpochInfo(uint256,address,uint256)`

```solidity
/// @dev Return the VaultInfo for the given epochId, vault
///  @notice Requires `prevEpochTotalSupply` to allow optimized math in case of non-accrual
///      If an accrual happened during `epochId` it will read data from storage (expensive)
///      If no accrual happened (optimistic case), it will use `prevEpochTotalSupply` to compute the rest of the values
///  @param epochId - epochId for which to get the info
///  @param vault - address of which you want the info of
///  @param prevEpochTotalSupply - previously known total supply, to save gas
///  @return info - see {VaultInfo}
function _getVaultNextEpochInfo(uint256 epochId, address vault, uint256 prevEpochTotalSupply) internal view returns (VaultInfo memory info) {
    uint256 lastAccrueTime = lastAccruedTimestamp[epochId][vault];
    if (lastAccrueTime == 0) {
        info.timeLeftToAccrue = SECONDS_PER_EPOCH;
    } else {
        Epoch memory epochData = getEpochData(epochId);
        if (lastAccrueTime >= epochData.endTimestamp) {} else {
            unchecked {
                info.timeLeftToAccrue = _min(epochData.endTimestamp - lastAccrueTime, SECONDS_PER_EPOCH);
            }
        }
    }
    if (lastAccrueTime == 0) {
        info.vaultTotalSupply = prevEpochTotalSupply;
    } else {
        info.vaultTotalSupply = totalSupply[epochId][vault];
    }
    if (lastAccrueTime == 0) {
        info.vaultEpochTotalPoints = info.vaultTotalSupply * info.timeLeftToAccrue;
    } else {
        info.pointsInStorage = totalPoints[epochId][vault];
        info.vaultEpochTotalPoints = info.pointsInStorage + (info.vaultTotalSupply * info.timeLeftToAccrue);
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
- **totalSupply** (`mapping(uint256 => mapping(address => uint256))`)
- **totalPoints** (`mapping(uint256 => mapping(address => uint256))`)

## Call Tree

```
┌─ [0] ⚙️ FUNCTION: RewardsManager.getVaultNextEpochInfo(uint256,address,uint256) (NodeID: 0)
    💬 Args: [no args]
    👁️  Def: external
  ├─ [1] ⚙️ FUNCTION: RewardsManager.currentEpoch() (NodeID: 1)
  │   💬 Args: [no args]
  │   👁️  Def: public
  └─ [1] ⚙️ FUNCTION: RewardsManager._getVaultNextEpochInfo(uint256,address,uint256) (NodeID: 2)
      💬 Args: [epochId, vault, prevEpochTotalSupply]
      👁️  Def: internal
    ├─ [2] ⚙️ FUNCTION: RewardsManager.getEpochData(uint256) (NodeID: 3)
    │   💬 Args: [epochId]
    │   👁️  Def: public
    └─ [2] ⚙️ FUNCTION: RewardsManager._min(uint256,uint256) (NodeID: 4)
        💬 Args: [epochData.endTimestamp - lastAccrueTime, SECONDS_PER_EPOCH]
        👁️  Def: internal
```

## Documentation

### Function Documentation

@dev See `_getVaultNextEpochInfo`
