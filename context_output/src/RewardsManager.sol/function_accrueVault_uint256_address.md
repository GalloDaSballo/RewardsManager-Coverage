# Function: accrueVault(uint256,address)

**Contract**: [src/RewardsManager.sol/contract_RewardsManager.md]

## Metadata

- **Contract**: RewardsManager
- **Signature**: `accrueVault(uint256,address)`
- **Visibility**: public
- **Source Range**: 11270:1035:45

## Implementation

```solidity
/// @dev Given an epoch and vault, accrue it's totalPoints
///  @notice You need to accrue a vault before you can claim it's rewards
///  @notice You can accrue by calling this function to save gas if you haven't moved your funds in a while 
///      (or use the bulk function to claim)
///  @param epochId - the Epoch to accrue, cannot be a future one
///  @param vault - the vault to accrue
function accrueVault(uint256 epochId, address vault) public {
    require(epochId <= currentEpoch(), "Cannot see the future");
    (uint256 supply, bool shouldUpdate) = _getTotalSupplyAtEpoch(epochId, vault);
    if (shouldUpdate) {
        totalSupply[epochId][vault] = supply;
    }
    uint256 timeLeftToAccrue = _getVaultTimeLeftToAccrue(epochId, vault);
    if (timeLeftToAccrue == 0) {
        lastAccruedTimestamp[epochId][vault] = block.timestamp;
        return;
    }
    totalPoints[epochId][vault] += timeLeftToAccrue * supply;
    lastAccruedTimestamp[epochId][vault] = block.timestamp;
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
- **totalSupply** (`mapping(uint256 => mapping(address => uint256))`)

## State Variable Writes

- **totalSupply** (`mapping(uint256 => mapping(address => uint256))`)
- **lastAccruedTimestamp** (`mapping(uint256 => mapping(address => uint256))`)
- **totalPoints** (`mapping(uint256 => mapping(address => uint256))`)

## Call Tree

```
┌─ [0] ⚙️ FUNCTION: RewardsManager.accrueVault(uint256,address) (NodeID: 0)
    💬 Args: [no args]
    👁️  Def: public
  ├─ [1] ⚙️ FUNCTION: RewardsManager.currentEpoch() (NodeID: 1)
  │   💬 Args: [no args]
  │   👁️  Def: public
  ├─ [1] ⚙️ FUNCTION: RewardsManager._getTotalSupplyAtEpoch(uint256,address) (NodeID: 2)
  │   💬 Args: [epochId, vault]
  │   👁️  Def: internal
  └─ [1] ⚙️ FUNCTION: RewardsManager._getVaultTimeLeftToAccrue(uint256,address) (NodeID: 3)
      💬 Args: [epochId, vault]
      👁️  Def: internal
    ├─ [2] ⚙️ FUNCTION: RewardsManager.getEpochData(uint256) (NodeID: 4)
    │   💬 Args: [epochId]
    │   👁️  Def: public
    ├─ [2] ⚙️ FUNCTION: RewardsManager._min(uint256,uint256) (NodeID: 5)
    │   💬 Args: [block.timestamp, epochData.endTimestamp]
    │   👁️  Def: internal
    └─ [2] ⚙️ FUNCTION: RewardsManager._min(uint256,uint256) (NodeID: 6)
        💬 Args: [maxTime - lastAccrueTime, SECONDS_PER_EPOCH]
        👁️  Def: internal
```

## Documentation

### Function Documentation

@dev Given an epoch and vault, accrue it's totalPoints
 @notice You need to accrue a vault before you can claim it's rewards
 @notice You can accrue by calling this function to save gas if you haven't moved your funds in a while 
     (or use the bulk function to claim)
 @param epochId - the Epoch to accrue, cannot be a future one
 @param vault - the vault to accrue
