# Function: tear(struct RewardsManager.OptimizedClaimParams)

**Contract**: [src/RewardsManager.sol/contract_RewardsManager.md]

## Metadata

- **Contract**: RewardsManager
- **Signature**: `tear(struct RewardsManager.OptimizedClaimParams)`
- **Visibility**: external
- **Source Range**: 56782:4821:45

## Implementation

```solidity
/// @dev Given the Claim Values, perform bulk claims over multiple epochs, minimizing SSTOREs to save gas
///  @notice This is a DESTRUCTIVE claim, your onChain data will be deleted to make the claim cheaper
///  @notice Use this function if the vault emits-itself, otherwise use `reap`
///  @notice Benchmarked to cost about 1.5M gas for 1 year, 5 tokens claimed for 1 vault
///  @notice Benchmarked to cost about 670k gas for 1 year, 1 token claimed for 1 vault
///  @param params see {OptimizedClaimParams}
function tear(OptimizedClaimParams calldata params) external {
    require(params.epochStart <= params.epochEnd, "wrong math");
    address user = msg.sender;
    require(params.epochEnd < currentEpoch(), "only ended epochs");
    _requireNoDuplicates(params.tokens);
    (uint256 userBalanceAtEpochId, ) = _getBalanceAtEpoch(params.epochStart, params.vault, user);
    (uint256 vaultSupplyAtEpochId, ) = _getTotalSupplyAtEpoch(params.epochStart, params.vault);
    (uint256 startingContractBalance, ) = _getBalanceAtEpoch(params.epochStart, params.vault, address(this));
    uint256 tokensLength = params.tokens.length;
    uint256[] memory amounts = new uint256[](tokensLength);
    for (uint epochId = params.epochStart; epochId <= params.epochEnd; ) {
        UserInfo memory userInfo = _getUserNextEpochInfo(epochId, params.vault, user, userBalanceAtEpochId);
        VaultInfo memory vaultInfo = _getVaultNextEpochInfo(epochId, params.vault, vaultSupplyAtEpochId);
        UserInfo memory thisContractInfo = _getUserNextEpochInfo(epochId, params.vault, address(this), startingContractBalance);
        if (userInfo.userEpochTotalPoints == 0) {
            userBalanceAtEpochId = userInfo.balance;
            vaultSupplyAtEpochId = vaultInfo.vaultTotalSupply;
            startingContractBalance = thisContractInfo.balance;
            unchecked {
                ++epochId;
            }
            continue;
        }
        if (userInfo.pointsInStorage > 0) {
            delete points[epochId][params.vault][user];
        }
        for (uint256 i; i < tokensLength; ) {
            address token = params.tokens[i];
            require(pointsWithdrawn[epochId][params.vault][user][token] == 0, "already claimed");
            uint256 totalAdditionalReward = rewards[epochId][params.vault][token];
            amounts[i] += (totalAdditionalReward * userInfo.userEpochTotalPoints) / vaultInfo.vaultEpochTotalPoints;
            unchecked {
                ++i;
            }
        }
        unchecked {
            userBalanceAtEpochId = userInfo.balance;
            vaultSupplyAtEpochId = vaultInfo.vaultTotalSupply;
            startingContractBalance = thisContractInfo.balance;
        }
        unchecked {
            ++epochId;
        }
    }
    unchecked {
        delete points[params.epochEnd][params.vault][user];
        lastUserAccrueTimestamp[params.epochEnd][params.vault][user] = block.timestamp;
        delete shares[params.epochStart][params.vault][user];
        lastUserAccrueTimestamp[params.epochStart][params.vault][user] = block.timestamp;
        shares[params.epochEnd][params.vault][user] = userBalanceAtEpochId;
    }
    {
        for (uint256 i; i < tokensLength; ) {
            emit BulkClaimReward(params.epochStart, params.epochEnd, params.vault, params.tokens[i], amounts[i], user);
            IERC20(params.tokens[i]).safeTransfer(user, amounts[i]);
            unchecked {
                ++i;
            }
        }
    }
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

### _requireNoDuplicates(address[])

- **Kind**: internal
- **Source**: 41030:412:45
- **Link**: `src/RewardsManager.sol:RewardsManager:_requireNoDuplicates(address[])`

```solidity
/// @dev Checks that there's no duplicate addresses
///  @param arr - List to check for dups
function _requireNoDuplicates(address[] memory arr) internal pure {
    uint256 arrLength = arr.length;
    for (uint i; i < (arrLength - 1); ) {
        for (uint j = i + 1; j < arrLength; ) {
            require(arr[i] != arr[j], "dup");
            unchecked {
                ++j;
            }
        }
        unchecked {
            ++i;
        }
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

## External Calls

- **IERC20::safeTransfer(contract IERC20,address,uint256)**

## State Variable Reads

- **pointsWithdrawn** (`mapping(uint256 => mapping(address => mapping(address => mapping(address => uint256))))`)
- **rewards** (`mapping(uint256 => mapping(address => mapping(address => uint256)))`)
- **DEPLOY_TIME** (`uint256`)
- **SECONDS_PER_EPOCH** (`uint256`)
- **lastUserAccrueTimestamp** (`mapping(uint256 => mapping(address => mapping(address => uint256)))`)
- **shares** (`mapping(uint256 => mapping(address => mapping(address => uint256)))`)
- **lastAccruedTimestamp** (`mapping(uint256 => mapping(address => uint256))`)
- **totalSupply** (`mapping(uint256 => mapping(address => uint256))`)
- **points** (`mapping(uint256 => mapping(address => mapping(address => uint256)))`)
- **totalPoints** (`mapping(uint256 => mapping(address => uint256))`)

## State Variable Writes

- **points** (`mapping(uint256 => mapping(address => mapping(address => uint256)))`)
- **lastUserAccrueTimestamp** (`mapping(uint256 => mapping(address => mapping(address => uint256)))`)
- **shares** (`mapping(uint256 => mapping(address => mapping(address => uint256)))`)

## Call Tree

```
┌─ [0] ⚙️ FUNCTION: RewardsManager.tear(struct RewardsManager.OptimizedClaimParams) (NodeID: 0)
    💬 Args: [no args]
    👁️  Def: external
  ├─ [1] ⚙️ FUNCTION: RewardsManager.currentEpoch() (NodeID: 1)
  │   💬 Args: [no args]
  │   👁️  Def: public
  ├─ [1] ⚙️ FUNCTION: RewardsManager._requireNoDuplicates(address[]) (NodeID: 2)
  │   💬 Args: [params.tokens]
  │   👁️  Def: internal
  ├─ [1] ⚙️ FUNCTION: RewardsManager._getBalanceAtEpoch(uint256,address,address) (NodeID: 3)
  │   💬 Args: [params.epochStart, params.vault, user]
  │   👁️  Def: internal
  ├─ [1] ⚙️ FUNCTION: RewardsManager._getTotalSupplyAtEpoch(uint256,address) (NodeID: 4)
  │   💬 Args: [params.epochStart, params.vault]
  │   👁️  Def: internal
  ├─ [1] ⚙️ FUNCTION: RewardsManager._getBalanceAtEpoch(uint256,address,address) (NodeID: 5)
  │   💬 Args: [params.epochStart, params.vault, address(this)]
  │   👁️  Def: internal
  ├─ [1] ⚙️ FUNCTION: RewardsManager._getUserNextEpochInfo(uint256,address,address,uint256) (NodeID: 6)
  │   💬 Args: [epochId, params.vault, user, userBalanceAtEpochId]
  │   👁️  Def: internal
  │ ├─ [2] ⚙️ FUNCTION: RewardsManager.getEpochData(uint256) (NodeID: 7)
  │ │   💬 Args: [epochId]
  │ │   👁️  Def: public
  │ └─ [2] ⚙️ FUNCTION: RewardsManager._min(uint256,uint256) (NodeID: 8)
  │     💬 Args: [epochData.endTimestamp - lastBalanceChangeTime, SECONDS_PER_EPOCH]
  │     👁️  Def: internal
  ├─ [1] ⚙️ FUNCTION: RewardsManager._getVaultNextEpochInfo(uint256,address,uint256) (NodeID: 9)
  │   💬 Args: [epochId, params.vault, vaultSupplyAtEpochId]
  │   👁️  Def: internal
  │ ├─ [2] ⚙️ FUNCTION: RewardsManager.getEpochData(uint256) (NodeID: 10)
  │ │   💬 Args: [epochId]
  │ │   👁️  Def: public
  │ └─ [2] ⚙️ FUNCTION: RewardsManager._min(uint256,uint256) (NodeID: 11)
  │     💬 Args: [epochData.endTimestamp - lastAccrueTime, SECONDS_PER_EPOCH]
  │     👁️  Def: internal
  └─ [1] ⚙️ FUNCTION: RewardsManager._getUserNextEpochInfo(uint256,address,address,uint256) (NodeID: 12)
      💬 Args: [epochId, params.vault, address(this), startingContractBalance]
      👁️  Def: internal
    ├─ [2] ⚙️ FUNCTION: RewardsManager.getEpochData(uint256) (NodeID: 13)
    │   💬 Args: [epochId]
    │   👁️  Def: public
    └─ [2] ⚙️ FUNCTION: RewardsManager._min(uint256,uint256) (NodeID: 14)
        💬 Args: [epochData.endTimestamp - lastBalanceChangeTime, SECONDS_PER_EPOCH]
        👁️  Def: internal
```

## Documentation

### Function Documentation

@dev Given the Claim Values, perform bulk claims over multiple epochs, minimizing SSTOREs to save gas
 @notice This is a DESTRUCTIVE claim, your onChain data will be deleted to make the claim cheaper
 @notice Use this function if the vault emits-itself, otherwise use `reap`
 @notice Benchmarked to cost about 1.5M gas for 1 year, 5 tokens claimed for 1 vault
 @notice Benchmarked to cost about 670k gas for 1 year, 1 token claimed for 1 vault
 @param params see {OptimizedClaimParams}
