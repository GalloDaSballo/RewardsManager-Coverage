# Function: notifyTransfer(address,address,uint256)

**Contract**: [src/RewardsManager.sol/contract_RewardsManager.md]

## Metadata

- **Contract**: RewardsManager
- **Signature**: `notifyTransfer(address,address,uint256)`
- **Visibility**: external
- **Source Range**: 7767:602:45

## Implementation

```solidity
/// @dev This is used by external contracts to notify a change in balances
///  @notice The handling of changes requires accruing points until now
///  @notice After that, just change the balances
///  @notice This contract is effectively tracking the balances of all users, this is pretty expensive
///  @param from - sender of amount. address(0) represents a deposit
///  @param to - receiver of amount. address(0) represents a withdrawal
///  @param amount - quantity sent
function notifyTransfer(address from, address to, uint256 amount) external {
    require(from != to, "Cannot transfer to yourself");
    if (from == address(0)) {
        _handleDeposit(msg.sender, to, amount);
    } else if (to == address(0)) {
        _handleWithdrawal(msg.sender, from, amount);
    } else {
        _handleTransfer(msg.sender, from, to, amount);
    }
    emit Transfer(msg.sender, from, to, amount);
}
```

## Related Implementations

### _handleDeposit(address,address,uint256)

- **Kind**: internal
- **Source**: 8580:561:45
- **Link**: `src/RewardsManager.sol:RewardsManager:_handleDeposit(address,address,uint256)`

```solidity
/// @dev handles a deposit for vault, to address of amount
///  @param vault - address for which the balance is changing
///  @param to - receiver of amount
///  @param amount - quantity sent
function _handleDeposit(address vault, address to, uint256 amount) internal {
    uint256 cachedCurrentEpoch = currentEpoch();
    accrueUser(cachedCurrentEpoch, vault, to);
    accrueVault(cachedCurrentEpoch, vault);
    unchecked {
        shares[cachedCurrentEpoch][vault][to] += amount;
    }
    totalSupply[cachedCurrentEpoch][vault] += amount;
}
```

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

### accrueUser(uint256,address,address)

- **Kind**: internal
- **Source**: 17086:1438:45
- **Link**: `src/RewardsManager.sol:RewardsManager:accrueUser(uint256,address,address)`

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

### accrueVault(uint256,address)

- **Kind**: internal
- **Source**: 11270:1035:45
- **Link**: `src/RewardsManager.sol:RewardsManager:accrueVault(uint256,address)`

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

### _handleWithdrawal(address,address,uint256)

- **Kind**: internal
- **Source**: 9357:526:45
- **Link**: `src/RewardsManager.sol:RewardsManager:_handleWithdrawal(address,address,uint256)`

```solidity
/// @dev handles a withdraw for vault, from address of amount
///  @param vault - address for which the balance is changing
///  @param from - receiver of amount
///  @param amount - quantity sent
function _handleWithdrawal(address vault, address from, uint256 amount) internal {
    uint256 cachedCurrentEpoch = currentEpoch();
    accrueUser(cachedCurrentEpoch, vault, from);
    accrueVault(cachedCurrentEpoch, vault);
    shares[cachedCurrentEpoch][vault][from] -= amount;
    totalSupply[cachedCurrentEpoch][vault] -= amount;
}
```

### _handleTransfer(address,address,address,uint256)

- **Kind**: internal
- **Source**: 10147:670:45
- **Link**: `src/RewardsManager.sol:RewardsManager:_handleTransfer(address,address,address,uint256)`

```solidity
/// @dev handles a transfer for vault, from address to address of amount
///  @param vault - address for which the balance is changing
///  @param from - sender of amount
///  @param to - receiver of amount
///  @param amount - quantity sent
function _handleTransfer(address vault, address from, address to, uint256 amount) internal {
    uint256 cachedCurrentEpoch = currentEpoch();
    accrueUser(cachedCurrentEpoch, vault, from);
    accrueUser(cachedCurrentEpoch, vault, to);
    unchecked {
        shares[cachedCurrentEpoch][vault][to] += amount;
    }
    shares[cachedCurrentEpoch][vault][from] -= amount;
}
```

## State Variable Reads

- **DEPLOY_TIME** (`uint256`)
- **SECONDS_PER_EPOCH** (`uint256`)
- **lastUserAccrueTimestamp** (`mapping(uint256 => mapping(address => mapping(address => uint256)))`)
- **shares** (`mapping(uint256 => mapping(address => mapping(address => uint256)))`)
- **lastAccruedTimestamp** (`mapping(uint256 => mapping(address => uint256))`)
- **totalSupply** (`mapping(uint256 => mapping(address => uint256))`)

## State Variable Writes

- **shares** (`mapping(uint256 => mapping(address => mapping(address => uint256)))`)
- **totalSupply** (`mapping(uint256 => mapping(address => uint256))`)
- **lastUserAccrueTimestamp** (`mapping(uint256 => mapping(address => mapping(address => uint256)))`)
- **points** (`mapping(uint256 => mapping(address => mapping(address => uint256)))`)
- **lastAccruedTimestamp** (`mapping(uint256 => mapping(address => uint256))`)
- **totalPoints** (`mapping(uint256 => mapping(address => uint256))`)

## Call Tree

```
┌─ [0] ⚙️ FUNCTION: RewardsManager.notifyTransfer(address,address,uint256) (NodeID: 0)
    💬 Args: [no args]
    👁️  Def: external
  ├─ [1] ⚙️ FUNCTION: RewardsManager._handleDeposit(address,address,uint256) (NodeID: 1)
  │   💬 Args: [msg.sender, to, amount]
  │   👁️  Def: internal
  │ ├─ [2] ⚙️ FUNCTION: RewardsManager.currentEpoch() (NodeID: 2)
  │ │   💬 Args: [no args]
  │ │   👁️  Def: public
  │ ├─ [2] ⚙️ FUNCTION: RewardsManager.accrueUser(uint256,address,address) (NodeID: 3)
  │ │   💬 Args: [cachedCurrentEpoch, vault, to]
  │ │   👁️  Def: public
  │ │ ├─ [3] ⚙️ FUNCTION: RewardsManager.currentEpoch() (NodeID: 4)
  │ │ │   💬 Args: [no args]
  │ │ │   👁️  Def: public
  │ │ ├─ [3] ⚙️ FUNCTION: RewardsManager._getBalanceAtEpoch(uint256,address,address) (NodeID: 5)
  │ │ │   💬 Args: [epochId, vault, user]
  │ │ │   👁️  Def: internal
  │ │ └─ [3] ⚙️ FUNCTION: RewardsManager._getUserTimeLeftToAccrue(uint256,address,address) (NodeID: 6)
  │ │     💬 Args: [epochId, vault, user]
  │ │     👁️  Def: internal
  │ │   ├─ [4] ⚙️ FUNCTION: RewardsManager.getEpochData(uint256) (NodeID: 7)
  │ │   │   💬 Args: [epochId]
  │ │   │   👁️  Def: public
  │ │   ├─ [4] ⚙️ FUNCTION: RewardsManager._min(uint256,uint256) (NodeID: 8)
  │ │   │   💬 Args: [block.timestamp, epochData.endTimestamp]
  │ │   │   👁️  Def: internal
  │ │   └─ [4] ⚙️ FUNCTION: RewardsManager._min(uint256,uint256) (NodeID: 9)
  │ │       💬 Args: [maxTime - lastBalanceChangeTime, SECONDS_PER_EPOCH]
  │ │       👁️  Def: internal
  │ └─ [2] ⚙️ FUNCTION: RewardsManager.accrueVault(uint256,address) (NodeID: 10)
  │     💬 Args: [cachedCurrentEpoch, vault]
  │     👁️  Def: public
  │   ├─ [3] ⚙️ FUNCTION: RewardsManager.currentEpoch() (NodeID: 11)
  │   │   💬 Args: [no args]
  │   │   👁️  Def: public
  │   ├─ [3] ⚙️ FUNCTION: RewardsManager._getTotalSupplyAtEpoch(uint256,address) (NodeID: 12)
  │   │   💬 Args: [epochId, vault]
  │   │   👁️  Def: internal
  │   └─ [3] ⚙️ FUNCTION: RewardsManager._getVaultTimeLeftToAccrue(uint256,address) (NodeID: 13)
  │       💬 Args: [epochId, vault]
  │       👁️  Def: internal
  │     ├─ [4] ⚙️ FUNCTION: RewardsManager.getEpochData(uint256) (NodeID: 14)
  │     │   💬 Args: [epochId]
  │     │   👁️  Def: public
  │     ├─ [4] ⚙️ FUNCTION: RewardsManager._min(uint256,uint256) (NodeID: 15)
  │     │   💬 Args: [block.timestamp, epochData.endTimestamp]
  │     │   👁️  Def: internal
  │     └─ [4] ⚙️ FUNCTION: RewardsManager._min(uint256,uint256) (NodeID: 16)
  │         💬 Args: [maxTime - lastAccrueTime, SECONDS_PER_EPOCH]
  │         👁️  Def: internal
  ├─ [1] ⚙️ FUNCTION: RewardsManager._handleWithdrawal(address,address,uint256) (NodeID: 17)
  │   💬 Args: [msg.sender, from, amount]
  │   👁️  Def: internal
  │ ├─ [2] ⚙️ FUNCTION: RewardsManager.currentEpoch() (NodeID: 18)
  │ │   💬 Args: [no args]
  │ │   👁️  Def: public
  │ ├─ [2] ⚙️ FUNCTION: RewardsManager.accrueUser(uint256,address,address) (NodeID: 19)
  │ │   💬 Args: [cachedCurrentEpoch, vault, from]
  │ │   👁️  Def: public
  │ │ ├─ [3] ⚙️ FUNCTION: RewardsManager.currentEpoch() (NodeID: 20)
  │ │ │   💬 Args: [no args]
  │ │ │   👁️  Def: public
  │ │ ├─ [3] ⚙️ FUNCTION: RewardsManager._getBalanceAtEpoch(uint256,address,address) (NodeID: 21)
  │ │ │   💬 Args: [epochId, vault, user]
  │ │ │   👁️  Def: internal
  │ │ └─ [3] ⚙️ FUNCTION: RewardsManager._getUserTimeLeftToAccrue(uint256,address,address) (NodeID: 22)
  │ │     💬 Args: [epochId, vault, user]
  │ │     👁️  Def: internal
  │ │   ├─ [4] ⚙️ FUNCTION: RewardsManager.getEpochData(uint256) (NodeID: 23)
  │ │   │   💬 Args: [epochId]
  │ │   │   👁️  Def: public
  │ │   ├─ [4] ⚙️ FUNCTION: RewardsManager._min(uint256,uint256) (NodeID: 24)
  │ │   │   💬 Args: [block.timestamp, epochData.endTimestamp]
  │ │   │   👁️  Def: internal
  │ │   └─ [4] ⚙️ FUNCTION: RewardsManager._min(uint256,uint256) (NodeID: 25)
  │ │       💬 Args: [maxTime - lastBalanceChangeTime, SECONDS_PER_EPOCH]
  │ │       👁️  Def: internal
  │ └─ [2] ⚙️ FUNCTION: RewardsManager.accrueVault(uint256,address) (NodeID: 26)
  │     💬 Args: [cachedCurrentEpoch, vault]
  │     👁️  Def: public
  │   ├─ [3] ⚙️ FUNCTION: RewardsManager.currentEpoch() (NodeID: 27)
  │   │   💬 Args: [no args]
  │   │   👁️  Def: public
  │   ├─ [3] ⚙️ FUNCTION: RewardsManager._getTotalSupplyAtEpoch(uint256,address) (NodeID: 28)
  │   │   💬 Args: [epochId, vault]
  │   │   👁️  Def: internal
  │   └─ [3] ⚙️ FUNCTION: RewardsManager._getVaultTimeLeftToAccrue(uint256,address) (NodeID: 29)
  │       💬 Args: [epochId, vault]
  │       👁️  Def: internal
  │     ├─ [4] ⚙️ FUNCTION: RewardsManager.getEpochData(uint256) (NodeID: 30)
  │     │   💬 Args: [epochId]
  │     │   👁️  Def: public
  │     ├─ [4] ⚙️ FUNCTION: RewardsManager._min(uint256,uint256) (NodeID: 31)
  │     │   💬 Args: [block.timestamp, epochData.endTimestamp]
  │     │   👁️  Def: internal
  │     └─ [4] ⚙️ FUNCTION: RewardsManager._min(uint256,uint256) (NodeID: 32)
  │         💬 Args: [maxTime - lastAccrueTime, SECONDS_PER_EPOCH]
  │         👁️  Def: internal
  └─ [1] ⚙️ FUNCTION: RewardsManager._handleTransfer(address,address,address,uint256) (NodeID: 33)
      💬 Args: [msg.sender, from, to, amount]
      👁️  Def: internal
    ├─ [2] ⚙️ FUNCTION: RewardsManager.currentEpoch() (NodeID: 34)
    │   💬 Args: [no args]
    │   👁️  Def: public
    ├─ [2] ⚙️ FUNCTION: RewardsManager.accrueUser(uint256,address,address) (NodeID: 35)
    │   💬 Args: [cachedCurrentEpoch, vault, from]
    │   👁️  Def: public
    │ ├─ [3] ⚙️ FUNCTION: RewardsManager.currentEpoch() (NodeID: 36)
    │ │   💬 Args: [no args]
    │ │   👁️  Def: public
    │ ├─ [3] ⚙️ FUNCTION: RewardsManager._getBalanceAtEpoch(uint256,address,address) (NodeID: 37)
    │ │   💬 Args: [epochId, vault, user]
    │ │   👁️  Def: internal
    │ └─ [3] ⚙️ FUNCTION: RewardsManager._getUserTimeLeftToAccrue(uint256,address,address) (NodeID: 38)
    │     💬 Args: [epochId, vault, user]
    │     👁️  Def: internal
    │   ├─ [4] ⚙️ FUNCTION: RewardsManager.getEpochData(uint256) (NodeID: 39)
    │   │   💬 Args: [epochId]
    │   │   👁️  Def: public
    │   ├─ [4] ⚙️ FUNCTION: RewardsManager._min(uint256,uint256) (NodeID: 40)
    │   │   💬 Args: [block.timestamp, epochData.endTimestamp]
    │   │   👁️  Def: internal
    │   └─ [4] ⚙️ FUNCTION: RewardsManager._min(uint256,uint256) (NodeID: 41)
    │       💬 Args: [maxTime - lastBalanceChangeTime, SECONDS_PER_EPOCH]
    │       👁️  Def: internal
    └─ [2] ⚙️ FUNCTION: RewardsManager.accrueUser(uint256,address,address) (NodeID: 42)
        💬 Args: [cachedCurrentEpoch, vault, to]
        👁️  Def: public
      ├─ [3] ⚙️ FUNCTION: RewardsManager.currentEpoch() (NodeID: 43)
      │   💬 Args: [no args]
      │   👁️  Def: public
      ├─ [3] ⚙️ FUNCTION: RewardsManager._getBalanceAtEpoch(uint256,address,address) (NodeID: 44)
      │   💬 Args: [epochId, vault, user]
      │   👁️  Def: internal
      └─ [3] ⚙️ FUNCTION: RewardsManager._getUserTimeLeftToAccrue(uint256,address,address) (NodeID: 45)
          💬 Args: [epochId, vault, user]
          👁️  Def: internal
        ├─ [4] ⚙️ FUNCTION: RewardsManager.getEpochData(uint256) (NodeID: 46)
        │   💬 Args: [epochId]
        │   👁️  Def: public
        ├─ [4] ⚙️ FUNCTION: RewardsManager._min(uint256,uint256) (NodeID: 47)
        │   💬 Args: [block.timestamp, epochData.endTimestamp]
        │   👁️  Def: internal
        └─ [4] ⚙️ FUNCTION: RewardsManager._min(uint256,uint256) (NodeID: 48)
            💬 Args: [maxTime - lastBalanceChangeTime, SECONDS_PER_EPOCH]
            👁️  Def: internal
```

## Documentation

### Function Documentation

@dev This is used by external contracts to notify a change in balances
 @notice The handling of changes requires accruing points until now
 @notice After that, just change the balances
 @notice This contract is effectively tracking the balances of all users, this is pretty expensive
 @param from - sender of amount. address(0) represents a deposit
 @param to - receiver of amount. address(0) represents a withdrawal
 @param amount - quantity sent
