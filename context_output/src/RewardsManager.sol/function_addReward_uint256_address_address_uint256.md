# Function: addReward(uint256,address,address,uint256)

**Contract**: [src/RewardsManager.sol/contract_RewardsManager.md]

## Metadata

- **Contract**: RewardsManager
- **Signature**: `addReward(uint256,address,address,uint256)`
- **Visibility**: external
- **Source Range**: 40052:845:45

## Implementation

```solidity
/// @notice Add an additional reward for the current epoch
///  @notice No particular rationale as to why we wouldn't allow to send rewards for older epochs or future epochs
///  @notice The typical use case is for this contract to receive certain rewards that would be sent to the badgerTree
///  @notice nonReentrant because tokens could inflate rewards, this would only apply to the specific token, see reports for more
///  @param epochId - Epoch for which to add the reward
///  @param vault - Which vault are you adding a reward to
///  @param token - Which token are you adding as reward
///  @param amount - How much of the token to add
function addReward(uint256 epochId, address vault, address token, uint256 amount) external nonReentrant() {
    uint256 cachedCurrentEpoch = currentEpoch();
    require(epochId >= cachedCurrentEpoch, "Cannot add to past");
    require(vault != address(0), "youtu.be/F3L376eH09Q");
    uint256 startBalance = IERC20(token).balanceOf(address(this));
    IERC20(token).safeTransferFrom(msg.sender, address(this), amount);
    uint256 endBalance = IERC20(token).balanceOf(address(this));
    uint256 diff = endBalance - startBalance;
    unchecked {
        rewards[epochId][vault][token] += diff;
    }
    emit AddReward(epochId, vault, token, diff, msg.sender);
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
┌─ [0] ⚙️ FUNCTION: RewardsManager.addReward(uint256,address,address,uint256) (NodeID: 0)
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

@notice Add an additional reward for the current epoch
 @notice No particular rationale as to why we wouldn't allow to send rewards for older epochs or future epochs
 @notice The typical use case is for this contract to receive certain rewards that would be sent to the badgerTree
 @notice nonReentrant because tokens could inflate rewards, this would only apply to the specific token, see reports for more
 @param epochId - Epoch for which to add the reward
 @param vault - Which vault are you adding a reward to
 @param token - Which token are you adding as reward
 @param amount - How much of the token to add
