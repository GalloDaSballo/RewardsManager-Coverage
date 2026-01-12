# Function: accrueUser(uint256,address,address)

**Contract**: [src/RewardsManager.sol/contract_RewardsManager.md]

## Metadata

- **Contract**: RewardsManager
- **Signature**: `accrueUser(uint256,address,address)`
- **Visibility**: public
- **Source Range**: 17086:1438:45

## Implementation

```solidity
/// @dev Accrue points gained during this epoch
///  @notice This is called for both receiving, sending, depositing and withdrawing, any time the user balance changes
///  @notice To properly accrue for this epoch:
///  @notice Figure out the time passed since last accrue (max is start of epoch)
///  @notice Figure out their points (their current balance) (before we update)
///  @notice Just multiply the points * the time, those are the points they've earned
///  @param epochId - id of epoch that you want to accrue points for
///  @param vault - address under which you want to accrue
///  @param user - address you want to accrue
function accrueUser(uint256 epochId, address vault, address user) public {
    require(epochId <= currentEpoch(), "only ended epochs");
    (uint256 currentBalance, bool shouldUpdate) = _getBalanceAtEpoch(epochId, vault, user);
    if (shouldUpdate) {
        shares[epochId][vault][user] = currentBalance;
    }
    if (currentBalance == 0) {
        lastUserAccrueTimestamp[epochId][vault][user] = block.timestamp;
        return;
    }
    uint256 timeLeftToAccrue = _getUserTimeLeftToAccrue(epochId, vault, user);
    if (timeLeftToAccrue == 0) {
        lastUserAccrueTimestamp[epochId][vault][user] = block.timestamp;
        return;
    }
    unchecked {
        points[epochId][vault][user] += timeLeftToAccrue * currentBalance;
    }
    lastUserAccrueTimestamp[epochId][vault][user] = block.timestamp;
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
- **shares** (`mapping(uint256 => mapping(address => mapping(address => uint256)))`)

## State Variable Writes

- **shares** (`mapping(uint256 => mapping(address => mapping(address => uint256)))`)
- **lastUserAccrueTimestamp** (`mapping(uint256 => mapping(address => mapping(address => uint256)))`)
- **points** (`mapping(uint256 => mapping(address => mapping(address => uint256)))`)

## Call Tree

```
┌─ [0] ⚙️ FUNCTION: RewardsManager.accrueUser(uint256,address,address) (NodeID: 0)
    💬 Args: [no args]
    👁️  Def: public
  ├─ [1] ⚙️ FUNCTION: RewardsManager.currentEpoch() (NodeID: 1)
  │   💬 Args: [no args]
  │   👁️  Def: public
  ├─ [1] ⚙️ FUNCTION: RewardsManager._getBalanceAtEpoch(uint256,address,address) (NodeID: 2)
  │   💬 Args: [epochId, vault, user]
  │   👁️  Def: internal
  └─ [1] ⚙️ FUNCTION: RewardsManager._getUserTimeLeftToAccrue(uint256,address,address) (NodeID: 3)
      💬 Args: [epochId, vault, user]
      👁️  Def: internal
    ├─ [2] ⚙️ FUNCTION: RewardsManager.getEpochData(uint256) (NodeID: 4)
    │   💬 Args: [epochId]
    │   👁️  Def: public
    ├─ [2] ⚙️ FUNCTION: RewardsManager._min(uint256,uint256) (NodeID: 5)
    │   💬 Args: [block.timestamp, epochData.endTimestamp]
    │   👁️  Def: internal
    └─ [2] ⚙️ FUNCTION: RewardsManager._min(uint256,uint256) (NodeID: 6)
        💬 Args: [maxTime - lastBalanceChangeTime, SECONDS_PER_EPOCH]
        👁️  Def: internal
```

## Documentation

### Function Documentation

@dev Accrue points gained during this epoch
 @notice This is called for both receiving, sending, depositing and withdrawing, any time the user balance changes
 @notice To properly accrue for this epoch:
 @notice Figure out the time passed since last accrue (max is start of epoch)
 @notice Figure out their points (their current balance) (before we update)
 @notice Just multiply the points * the time, those are the points they've earned
 @param epochId - id of epoch that you want to accrue points for
 @param vault - address under which you want to accrue
 @param user - address you want to accrue
