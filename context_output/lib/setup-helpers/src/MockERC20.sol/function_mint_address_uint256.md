# Function: mint(address,uint256)

**Contract**: [lib/setup-helpers/src/MockERC20.sol/contract_MockERC20.md]

## Metadata

- **Contract**: MockERC20
- **Signature**: `mint(address,uint256)`
- **Visibility**: public
- **Source Range**: 6814:89:41

## Implementation

```solidity
function mint(address to, uint256 value) virtual public {
    _mint(to, value);
}
```

## Related Implementations

### _mint(address,uint256)

- **Kind**: internal
- **Source**: 6003:325:41
- **Link**: `lib/setup-helpers/src/MockERC20.sol:ERC20:_mint(address,uint256)`

```solidity
function _mint(address to, uint256 amount) virtual internal {
    totalSupply += amount;
    unchecked {
        balanceOf[to] += amount;
    }
    emit Transfer(address(0), to, amount);
}
```

## State Variable Writes

- **totalSupply** (`uint256`)
- **balanceOf** (`mapping(address => uint256)`)

## Call Tree

```
┌─ [0] ⚙️ FUNCTION: MockERC20.mint(address,uint256) (NodeID: 0)
    💬 Args: [no args]
    👁️  Def: public
  └─ [1] ⚙️ FUNCTION: ERC20._mint(address,uint256) (NodeID: 1)
      💬 Args: [to, value]
      👁️  Def: internal
```
