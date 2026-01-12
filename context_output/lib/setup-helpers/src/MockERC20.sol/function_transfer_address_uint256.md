# Function: transfer(address,uint256)

**Contract**: [lib/setup-helpers/src/MockERC20.sol/contract_MockERC20.md]

## Metadata

- **Contract**: MockERC20
- **Signature**: `transfer(address,uint256)`
- **Visibility**: public
- **Source Range**: 2647:373:41
- **Inherited From**: ERC20

## Implementation

```solidity
function transfer(address to, uint256 amount) virtual public returns (bool) {
    balanceOf[msg.sender] -= amount;
    unchecked {
        balanceOf[to] += amount;
    }
    emit Transfer(msg.sender, to, amount);
    return true;
}
```

## State Variable Writes

- **balanceOf** (`mapping(address => uint256)`)

## Call Tree

```
┌─ [0] ⚙️ FUNCTION: ERC20.transfer(address,uint256) (NodeID: 0)
    💬 Args: [no args]
    👁️  Def: public
```
