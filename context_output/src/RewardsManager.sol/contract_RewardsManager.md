# Contract: RewardsManager

## Metadata

- **Name**: RewardsManager
- **Type**: Contract
- **Path**: src/RewardsManager.sol
- **Documentation**: CONCLUSION
   Given the points, knowing the rewards amounts to distribute, you know how to split them at the end of each epoch

## State Variables

### NOT_ENTERED (inherited from ReentrancyGuard)

```solidity
uint256 private constant NOT_ENTERED = 1
```

### ENTERED (inherited from ReentrancyGuard)

```solidity
uint256 private constant ENTERED = 2
```

### _status (inherited from ReentrancyGuard)

```solidity
uint256 private _status
```

### DEPLOY_TIME

```solidity
uint256 public immutable DEPLOY_TIME
```

### SECONDS_PER_EPOCH

```solidity
uint256 public constant SECONDS_PER_EPOCH = 604800
```

### rewards

```solidity
mapping(uint256 => mapping(address => mapping(address => uint256))) public rewards
```

### rewardsInfo

```solidity
mapping(uint256 => mapping(address => mapping(address => RewardInfo))) public rewardsInfo
```

### lastAccruedTimestamp

```solidity
mapping(uint256 => mapping(address => uint256)) public lastAccruedTimestamp
```

### lastUserAccrueTimestamp

```solidity
mapping(uint256 => mapping(address => mapping(address => uint256))) public lastUserAccrueTimestamp
```

### shares

```solidity
mapping(uint256 => mapping(address => mapping(address => uint256))) public shares
```

### totalSupply

```solidity
mapping(uint256 => mapping(address => uint256)) public totalSupply
```

### points

```solidity
mapping(uint256 => mapping(address => mapping(address => uint256))) public points
```

### pointsWithdrawn

```solidity
mapping(uint256 => mapping(address => mapping(address => mapping(address => uint256)))) public pointsWithdrawn
```

### totalPoints

```solidity
mapping(uint256 => mapping(address => uint256)) public totalPoints
```

## Structs

### Epoch

```solidity
/// Used to store the start and end time for a epoch
struct Epoch {
    uint256 startTimestamp;
    uint256 endTimestamp;
}
```

### RewardInfo

```solidity
struct RewardInfo {
    uint256 total;
    uint256 lastAccruedTimestamp;
    uint256 pointsAtLastAccrue;
}
```

### UserInfo

```solidity
/// @dev Get the balance and timeLeft so you can calculate points for a user
///  @return balance - The balance of the user in this epoch
///  @return timeLeftToAccrue - How much time in the epoch left to accrue (userPoints + balance * timeLeftToAccrue == totalPoints)
///  @return userEpochTotalPoints - The totalPoints for a user, getting them from here will save gas
///  @return pointsInStorage - The total amount of points in storage for a given user
struct UserInfo {
    uint256 balance;
    uint256 timeLeftToAccrue;
    uint256 userEpochTotalPoints;
    uint256 pointsInStorage;
}
```

### VaultInfo

```solidity
/// @dev Get the totalSupply and timeLeft so you can calculate points for a vault
///  @return vaultTotalSupply - The totalSupply of the user in this epoch
///  @return timeLeftToAccrue - How much time in the epoch left to accrue (vaultPoints + vaultTotalSupply * timeLeftToAccrue == totalPoints)
///  @return vaultEpochTotalPoints - The totalPoints for a vault, getting them from here will save gas
///  @return pointsInStorage - The total amount of points in storage for a given vault
struct VaultInfo {
    uint256 vaultTotalSupply;
    uint256 timeLeftToAccrue;
    uint256 vaultEpochTotalPoints;
    uint256 pointsInStorage;
}
```

### OptimizedClaimParams

```solidity
/// @dev Parameters to claim a bulk of tokens for a given vault through the `reap` and `tear` destructive methods
///  @return epochStart - Start timestamp of the epoch in matter
///  @return epochEnd - End timestamp of the epoch in matter
///  @return vault - The address of the vault to claim rewards from
///  @return tokens - An array of the reward tokens to be claimed 
struct OptimizedClaimParams {
    uint256 epochStart;
    uint256 epochEnd;
    address vault;
    address[] tokens;
}
```

## Errors

### ReentrancyGuardReentrantCall (inherited from ReentrancyGuard)

```solidity
///  @dev Unauthorized reentrant call.
error ReentrancyGuardReentrantCall();
```

## Events

### Transfer

```solidity
event Transfer(address indexed vault, address indexed from, address indexed to, uint256 amount);
```

### AddReward

```solidity
event AddReward(uint256 epochId, address indexed vault, address indexed token, uint256 amount, address indexed sender);
```

### ClaimReward

```solidity
event ClaimReward(uint256 epochId, address indexed vault, address indexed token, uint256 amount, address indexed claimer);
```

### BulkClaimReward

```solidity
event BulkClaimReward(uint256 epochStart, uint256 epochEnd, address indexed vault, address indexed token, uint256 totalAmount, address indexed claimer);
```

## Public/External Functions

### constructor()

- **Signature**: `constructor()`
- **Visibility**: public
- **Source Range**: 6306:60:45
- **Details**: [function_constructor.md](./function_constructor.md)

**Signature:**
```solidity
constructor();
```

### currentEpoch()

- **Signature**: `currentEpoch()`
- **Visibility**: public
- **Source Range**: 6575:167:45
- **Details**: [function_currentEpoch.md](./function_currentEpoch.md)

**Signature:**
```solidity
/// @dev Returns the current epoch
///  @notice The first epoch is 1 as 0 is used as a null value flag in the contract
///  @return uint256 - Current epoch
function currentEpoch() public view returns (uint256);
```

### getEpochData(uint256)

- **Signature**: `getEpochData(uint256)`
- **Visibility**: public
- **Source Range**: 6949:279:45
- **Details**: [function_getEpochData_uint256.md](./function_getEpochData_uint256.md)

**Signature:**
```solidity
/// @dev Returns the start and end times for the Epoch
///  @param epochId - The epochId you want info of
///  @return Epoch - Epoch struct with the start and end time of the epoch in matter
function getEpochData(uint256 epochId) public view returns (Epoch memory);
```

### notifyTransfer(address,address,uint256)

- **Signature**: `notifyTransfer(address,address,uint256)`
- **Visibility**: external
- **Source Range**: 7767:602:45
- **Details**: [function_notifyTransfer_address_address_uint256.md](./function_notifyTransfer_address_address_uint256.md)

**Signature:**
```solidity
/// @dev This is used by external contracts to notify a change in balances
///  @notice The handling of changes requires accruing points until now
///  @notice After that, just change the balances
///  @notice This contract is effectively tracking the balances of all users, this is pretty expensive
///  @param from - sender of amount. address(0) represents a deposit
///  @param to - receiver of amount. address(0) represents a withdrawal
///  @param amount - quantity sent
function notifyTransfer(address from, address to, uint256 amount) external;
```

### accrueVault(uint256,address)

- **Signature**: `accrueVault(uint256,address)`
- **Visibility**: public
- **Source Range**: 11270:1035:45
- **Details**: [function_accrueVault_uint256_address.md](./function_accrueVault_uint256_address.md)

**Signature:**
```solidity
/// @dev Given an epoch and vault, accrue it's totalPoints
///  @notice You need to accrue a vault before you can claim it's rewards
///  @notice You can accrue by calling this function to save gas if you haven't moved your funds in a while 
///      (or use the bulk function to claim)
///  @param epochId - the Epoch to accrue, cannot be a future one
///  @param vault - the vault to accrue
function accrueVault(uint256 epochId, address vault) public;
```

### getVaultTimeLeftToAccrue(uint256,address)

- **Signature**: `getVaultTimeLeftToAccrue(uint256,address)`
- **Visibility**: external
- **Source Range**: 12356:233:45
- **Details**: [function_getVaultTimeLeftToAccrue_uint256_address.md](./function_getVaultTimeLeftToAccrue_uint256_address.md)

**Signature:**
```solidity
/// @dev see {_getVaultTimeLeftToAccrue}
function getVaultTimeLeftToAccrue(uint256 epochId, address vault) external view returns (uint256);
```

### getTotalSupplyAtEpoch(uint256,address)

- **Signature**: `getTotalSupplyAtEpoch(uint256,address)`
- **Visibility**: external
- **Source Range**: 13936:232:45
- **Details**: [function_getTotalSupplyAtEpoch_uint256_address.md](./function_getTotalSupplyAtEpoch_uint256_address.md)

**Signature:**
```solidity
/// @dev see {_getTotalSupplyAtEpoch}
function getTotalSupplyAtEpoch(uint256 epochId, address vault) external view returns (uint256, bool);
```

### accrueUser(uint256,address,address)

- **Signature**: `accrueUser(uint256,address,address)`
- **Visibility**: public
- **Source Range**: 17086:1438:45
- **Details**: [function_accrueUser_uint256_address_address.md](./function_accrueUser_uint256_address_address.md)

**Signature:**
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
function accrueUser(uint256 epochId, address vault, address user) public;
```

### getUserTimeLeftToAccrue(uint256,address,address)

- **Signature**: `getUserTimeLeftToAccrue(uint256,address,address)`
- **Visibility**: public
- **Source Range**: 18575:252:45
- **Details**: [function_getUserTimeLeftToAccrue_uint256_address_address.md](./function_getUserTimeLeftToAccrue_uint256_address_address.md)

**Signature:**
```solidity
/// @dev see `_getUserTimeLeftToAccrue`
function getUserTimeLeftToAccrue(uint256 epochId, address vault, address user) public view returns (uint256);
```

### getBalanceAtEpoch(uint256,address,address)

- **Signature**: `getBalanceAtEpoch(uint256,address,address)`
- **Visibility**: external
- **Source Range**: 20816:244:45
- **Details**: [function_getBalanceAtEpoch_uint256_address_address.md](./function_getBalanceAtEpoch_uint256_address_address.md)

**Signature:**
```solidity
/// @dev See `_getBalanceAtEpoch`
function getBalanceAtEpoch(uint256 epochId, address vault, address user) external view returns (uint256, bool);
```

### claimRewards(uint256[],address[],address[],address[])

- **Signature**: `claimRewards(uint256[],address[],address[],address[])`
- **Visibility**: external
- **Source Range**: 23998:1065:45
- **Details**: [function_claimRewards_uint256[]_address[]_address[]_address[].md](./function_claimRewards_uint256[]_address[]_address[]_address[].md)

**Signature:**
```solidity
/// @dev Allow to bulk claim rewards, each ith entry is used for a separate `claimReward`
///  @notice We may delete this function as you could just build a periphery contract for this
///  @param epochsToClaim - List of epochIds
///  @param vaults - List of Vaults
///  @param tokens - List of Tokens
///  @param users - List of Users
function claimRewards(uint256[] calldata epochsToClaim, address[] calldata vaults, address[] calldata tokens, address[] calldata users) external;
```

### claimRewardReferenceEmitting(uint256,address,address,address)

- **Signature**: `claimRewardReferenceEmitting(uint256,address,address,address)`
- **Visibility**: public
- **Source Range**: 25648:1645:45
- **Details**: [function_claimRewardReferenceEmitting_uint256_address_address_address.md](./function_claimRewardReferenceEmitting_uint256_address_address_address.md)

**Signature:**
```solidity
/// @dev Claim one Token Reward for a specific epoch, vault and user
///  @notice Reference version of the function, fully onChain, fully in storage
///      This function is as expensive as it gets
///  @notice Anyone can claim on behalf of others
///  @notice Gas savings is fine as public / external matters only when using mem vs calldata for arrays
///  @param epochId - For EpochId deposit are you claiming
///  @param vault - Which vault are you claiming
///  @param token - Which token reward to claim
///  @param user - Who to claim for
function claimRewardReferenceEmitting(uint256 epochId, address vault, address token, address user) public;
```

### claimRewardEmitting(uint256,address,address,address)

- **Signature**: `claimRewardEmitting(uint256,address,address,address)`
- **Visibility**: public
- **Source Range**: 27585:1781:45
- **Details**: [function_claimRewardEmitting_uint256_address_address_address.md](./function_claimRewardEmitting_uint256_address_address_address.md)

**Signature:**
```solidity
/// @dev Claim Rewards, without accruing points, saves gas for one-off claims
///  @param epochId - For EpochId deposit are you claiming
///  @param vault - Which vault are you claiming
///  @param token - Which token reward to claim
///  @param user - Who to claim for
function claimRewardEmitting(uint256 epochId, address vault, address token, address user) public;
```

### claimReward(uint256,address,address,address)

- **Signature**: `claimReward(uint256,address,address,address)`
- **Visibility**: public
- **Source Range**: 29683:1539:45
- **Details**: [function_claimReward_uint256_address_address_address.md](./function_claimReward_uint256_address_address_address.md)

**Signature:**
```solidity
/// @dev Claim Rewards, without accruing points, for non-emitting vaults, saves gas for one-off claims
///  @param epochId - For EpochId deposit are you claiming
///  @param vault - Which vault are you claiming
///  @param token - Which token reward to claim
///  @param user - Who to claim for
function claimReward(uint256 epochId, address vault, address token, address user) public;
```

### claimBulkTokensOverMultipleEpochs(uint256,uint256,address,address[],address)

- **Signature**: `claimBulkTokensOverMultipleEpochs(uint256,uint256,address,address[],address)`
- **Visibility**: external
- **Source Range**: 31810:3021:45
- **Details**: [function_claimBulkTokensOverMultipleEpochs_uint256_uint256_address_address[]_address.md](./function_claimBulkTokensOverMultipleEpochs_uint256_uint256_address_address[]_address.md)

**Signature:**
```solidity
/// @dev Bulk claim all rewards for one vault over epochEnd - epochStart epochs (inclusive)
///  @notice You can't use this function if you've already withdrawn rewards for the epochs
///  @notice This function is useful if you claim once every X epochs, and want to bulk claim
///  @param epochStart - From which epoch (included) should you claim?
///  @param epochEnd - What's the last epoch (included) you want to claim to?
///  @param vault - Which vault are you claiming
///  @param tokens - List of tokens to claim
///  @param user - Who to claim for
function claimBulkTokensOverMultipleEpochs(uint256 epochStart, uint256 epochEnd, address vault, address[] calldata tokens, address user) external;
```

### addBulkRewardsLinearly(uint256,uint256,address,address,uint256)

- **Signature**: `addBulkRewardsLinearly(uint256,uint256,address,address,uint256)`
- **Visibility**: external
- **Source Range**: 35640:1440:45
- **Details**: [function_addBulkRewardsLinearly_uint256_uint256_address_address_uint256.md](./function_addBulkRewardsLinearly_uint256_uint256_address_address_uint256.md)

**Signature:**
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
function addBulkRewardsLinearly(uint256 epochStart, uint256 epochEnd, address vault, address token, uint256 total) external nonReentrant();
```

### addBulkRewards(uint256,uint256,address,address,uint256[])

- **Signature**: `addBulkRewards(uint256,uint256,address,address,uint256[])`
- **Visibility**: external
- **Source Range**: 37787:1589:45
- **Details**: [function_addBulkRewards_uint256_uint256_address_address_uint256[].md](./function_addBulkRewards_uint256_uint256_address_address_uint256[].md)

**Signature:**
```solidity
/// @dev Given start and epochEnd, add the token amounts of rewards for the interval specified
///  @notice Use this to save gas and do a custom distribution over multiple epochs
///      E.g. for Liquidity Mining where there's a curve (less rewards over time)
///  @notice Will not work with feeOnTransferTokens, use the addReward function for those
///  @param epochStart - From which epoch (included) do you wanna add reward to
///  @param epochEnd - What's the last epoch (included) you want to add rewards to
///  @param vault - Which vault are you claiming
///  @param token - Token you want to add as reward
///  @param amounts - Amounts, for each epoch to be added
function addBulkRewards(uint256 epochStart, uint256 epochEnd, address vault, address token, uint256[] calldata amounts) external nonReentrant();
```

### addReward(uint256,address,address,uint256)

- **Signature**: `addReward(uint256,address,address,uint256)`
- **Visibility**: external
- **Source Range**: 40052:845:45
- **Details**: [function_addReward_uint256_address_address_uint256.md](./function_addReward_uint256_address_address_uint256.md)

**Signature:**
```solidity
/// @notice Add an additional reward for the current epoch
///  @notice No particular rationale as to why we wouldn't allow to send rewards for older epochs or future epochs
///  @notice The typical use case is for this contract to receive certain rewards that would be sent to the badgerTree
///  @notice nonReentrant because tokens could inflate rewards, this would only apply to the specific token, see reports for more
///  @param epochId - Epoch for which to add the reward
///  @param vault - Which vault are you adding a reward to
///  @param token - Which token are you adding as reward
///  @param amount - How much of the token to add
function addReward(uint256 epochId, address vault, address token, uint256 amount) external nonReentrant();
```

### getUserNextEpochInfo(uint256,address,address,uint256)

- **Signature**: `getUserNextEpochInfo(uint256,address,address,uint256)`
- **Visibility**: external
- **Source Range**: 43777:296:45
- **Details**: [function_getUserNextEpochInfo_uint256_address_address_uint256.md](./function_getUserNextEpochInfo_uint256_address_address_uint256.md)

**Signature:**
```solidity
/// @dev See `_getUserNextEpochInfo`
function getUserNextEpochInfo(uint256 epochId, address vault, address user, uint256 prevEpochBalance) external view returns (UserInfo memory info);
```

### getVaultNextEpochInfo(uint256,address,uint256)

- **Signature**: `getVaultNextEpochInfo(uint256,address,uint256)`
- **Visibility**: external
- **Source Range**: 47509:287:45
- **Details**: [function_getVaultNextEpochInfo_uint256_address_uint256.md](./function_getVaultNextEpochInfo_uint256_address_uint256.md)

**Signature:**
```solidity
/// @dev See `_getVaultNextEpochInfo`
function getVaultNextEpochInfo(uint256 epochId, address vault, uint256 prevEpochTotalSupply) external view returns (VaultInfo memory info);
```

### reap(struct RewardsManager.OptimizedClaimParams)

- **Signature**: `reap(struct RewardsManager.OptimizedClaimParams)`
- **Visibility**: external
- **Source Range**: 51485:4762:45
- **Details**: [function_reap_struct_RewardsManager_OptimizedClaimParams.md](./function_reap_struct_RewardsManager_OptimizedClaimParams.md)

**Signature:**
```solidity
/// @dev Given the Claim Values, perform bulk claims over multiple epochs, minimizing SSTOREs to save gas
///  @notice This is a DESTRUCTIVE claim, your onChain data will be deleted to make the claim cheaper
///  @notice This function assume that the tokens will not be self-emitting vaults, saving you gas
///      use `tear` if if you need to claim from a vault that emits itself
///  @notice Benchmarked to cost about 1.3M gas for 1 year, 5 tokens claimed for 1 vault
///  @notice Benchmarked to cost about 532k gas for 1 year, 1 token claimed for 1 vault
///  @param params see {OptimizedClaimParams}
function reap(OptimizedClaimParams calldata params) external;
```

### tear(struct RewardsManager.OptimizedClaimParams)

- **Signature**: `tear(struct RewardsManager.OptimizedClaimParams)`
- **Visibility**: external
- **Source Range**: 56782:4821:45
- **Details**: [function_tear_struct_RewardsManager_OptimizedClaimParams.md](./function_tear_struct_RewardsManager_OptimizedClaimParams.md)

**Signature:**
```solidity
/// @dev Given the Claim Values, perform bulk claims over multiple epochs, minimizing SSTOREs to save gas
///  @notice This is a DESTRUCTIVE claim, your onChain data will be deleted to make the claim cheaper
///  @notice Use this function if the vault emits-itself, otherwise use `reap`
///  @notice Benchmarked to cost about 1.5M gas for 1 year, 5 tokens claimed for 1 vault
///  @notice Benchmarked to cost about 670k gas for 1 year, 1 token claimed for 1 vault
///  @param params see {OptimizedClaimParams}
function tear(OptimizedClaimParams calldata params) external;
```

### getClaimableBulkRewards(struct RewardsManager.OptimizedClaimParams,address)

- **Signature**: `getClaimableBulkRewards(struct RewardsManager.OptimizedClaimParams,address)`
- **Visibility**: external
- **Source Range**: 61913:2934:45
- **Details**: [function_getClaimableBulkRewards_struct_RewardsManager_OptimizedClaimParams_address.md](./function_getClaimableBulkRewards_struct_RewardsManager_OptimizedClaimParams_address.md)

**Signature:**
```solidity
/// @dev Given OptimizedClaimParams return a list of amounts claimable in bulk, ordered by the tokens
///  @param params see {OptimizedClaimParams}
///  @param user Address to run the check for
///  @return amounts - List of all amounts based on the params
function getClaimableBulkRewards(OptimizedClaimParams calldata params, address user) external view returns (uint256[] memory amounts);
```
