# Function: constructor()

**Contract**: [src/RewardsManager.sol/contract_RewardsManager.md]

## Metadata

- **Contract**: RewardsManager
- **Signature**: `constructor()`
- **Visibility**: public
- **Source Range**: 6306:60:45

## Implementation

```solidity
constructor() {
    DEPLOY_TIME = block.timestamp;
}
```

## State Variable Writes

- **DEPLOY_TIME** (`uint256`)

## Call Tree

```
┌─ [0] 🏗️ CONSTRUCTOR: RewardsManager.constructor() (NodeID: 0)
    💬 Args: [no args]
    🏗️  Contract: RewardsManager
```
