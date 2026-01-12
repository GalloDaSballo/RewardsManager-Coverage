# Function: addBulkRewardsLinearly(uint256,uint256,address,address,uint256)

**Contract**: [src/RewardsManager.sol/contract_RewardsManager.md]

## Metadata

- **Contract**: RewardsManager
- **Signature**: `addBulkRewardsLinearly(uint256,uint256,address,address,uint256)`
- **Visibility**: external
- **Source Range**: 35640:1440:45

## Implementation

```solidity
/// @dev Given start and epochEnd, add an equal split of amount of token for the given vault
///  @notice Use this to save gas and do a linear distribution over multiple epochs
///      E.g. for Liquidity Mining or to incentivize liquidity / rent it
///  @notice Will not work with feeOnTransferTokens, use the addReward function for those
///  @param epochStart - From which epoch (included) do you wanna add reward to
///  @param epochEnd - What's the last epoch (included) you want to add rewards to
///  @param vault - Which vault are you claiming
///  @param token - Token you want to add as reward
///  @param total - Total amount to send, must be divisible by `totalEpochs`
///      `total` / `totalEpochs` = amount for each epoch 
function addBulkRewardsLinearly(uint256 epochStart, uint256 epochEnd, address vault, address token, uint256 total) external nonReentrant() {
    require(epochStart >= currentEpoch(), "Cannot add to past");
    require(epochEnd >= epochStart, "Must add at least one epoch");
    require(vault != address(0), "youtu.be/F3L376eH09Q");
    uint256 totalEpochs;
    unchecked {
        totalEpochs = (epochEnd - epochStart) + 1;
    }
    require((total % totalEpochs) == 0, "must divide evenly");
    uint256 perEpoch = total / totalEpochs;
    uint256 startBalance = IERC20(token).balanceOf(address(this));
    IERC20(token).safeTransferFrom(msg.sender, address(this), total);
    uint256 endBalance = IERC20(token).balanceOf(address(this));
    require((endBalance - startBalance) == total, "no feeOnTransfer");
    for (uint256 epochId = epochStart; epochId <= epochEnd; ) {
        emit AddReward(epochId, vault, token, perEpoch, msg.sender);
        unchecked {
            rewards[epochId][vault][token] += perEpoch;
        }
        unchecked {
            ++epochId;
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

### nonReentrant()

- **Kind**: modifier
- **Source**: 2466:103:36
- **Link**: `lib/openzeppelin-contracts/contracts/utils/ReentrancyGuard.sol:ReentrancyGuard:nonReentrant()`

```solidity
///  @dev Prevents a contract from calling itself, directly or indirectly.
///  Calling a `nonReentrant` function from another `nonReentrant`
///  function is not supported. It is possible to prevent this from happening
///  by making the `nonReentrant` function external, and making it call a
///  `private` function that does the actual work.
modifier nonReentrant() {
    _nonReentrantBefore();
    _;
    _nonReentrantAfter();
}
```

### _nonReentrantBefore()

- **Kind**: internal
- **Source**: 2575:307:36
- **Link**: `lib/openzeppelin-contracts/contracts/utils/ReentrancyGuard.sol:ReentrancyGuard:_nonReentrantBefore()`

```solidity
function _nonReentrantBefore() private {
    if (_status == ENTERED) {
        revert ReentrancyGuardReentrantCall();
    }
    _status = ENTERED;
}
```

### _nonReentrantAfter()

- **Kind**: internal
- **Source**: 2888:208:36
- **Link**: `lib/openzeppelin-contracts/contracts/utils/ReentrancyGuard.sol:ReentrancyGuard:_nonReentrantAfter()`

```solidity
function _nonReentrantAfter() private {
    _status = NOT_ENTERED;
}
```

## External Calls

- **IERC20::balanceOf(address)**
- **IERC20::safeTransferFrom(contract IERC20,address,address,uint256)**

## State Variable Reads

- **DEPLOY_TIME** (`uint256`)
- **SECONDS_PER_EPOCH** (`uint256`)
- **_status** (`uint256`)
- **ENTERED** (`uint256`)
- **NOT_ENTERED** (`uint256`)

## State Variable Writes

- **rewards** (`mapping(uint256 => mapping(address => mapping(address => uint256)))`)
- **_status** (`uint256`)

## Call Tree

```
┌─ [0] ⚙️ FUNCTION: RewardsManager.addBulkRewardsLinearly(uint256,uint256,address,address,uint256) (NodeID: 0)
    💬 Args: [no args]
    👁️  Def: external
  ├─ [1] ⚙️ FUNCTION: RewardsManager.currentEpoch() (NodeID: 1)
  │   💬 Args: [no args]
  │   👁️  Def: public
  └─ [1] 🔒 MODIFIER: ReentrancyGuard.nonReentrant() (NodeID: 2)
      💬 Args: [no args]
    ├─ [2] ⚙️ FUNCTION: ReentrancyGuard._nonReentrantBefore() (NodeID: 3)
    │   💬 Args: [no args]
    │   👁️  Def: private
    └─ [2] ⚙️ FUNCTION: ReentrancyGuard._nonReentrantAfter() (NodeID: 4)
        💬 Args: [no args]
        👁️  Def: private
```

## Documentation

### Function Documentation

@dev Given start and epochEnd, add an equal split of amount of token for the given vault
 @notice Use this to save gas and do a linear distribution over multiple epochs
     E.g. for Liquidity Mining or to incentivize liquidity / rent it
 @notice Will not work with feeOnTransferTokens, use the addReward function for those
 @param epochStart - From which epoch (included) do you wanna add reward to
 @param epochEnd - What's the last epoch (included) you want to add rewards to
 @param vault - Which vault are you claiming
 @param token - Token you want to add as reward
 @param total - Total amount to send, must be divisible by `totalEpochs`
     `total` / `totalEpochs` = amount for each epoch 
