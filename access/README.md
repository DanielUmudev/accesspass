# Access Pass

A Clarity smart contract for managing tiered membership NFTs with expiration, benefits tracking, and configurable transfer restrictions.

## Overview

Access Pass enables organizations to issue and manage membership NFTs with different tiers, each offering unique benefits. Perfect for gyms, co-working spaces, subscription services, and loyalty programs requiring time-bound access control.

## Features

- **Four Membership Tiers**: Bronze, Silver, Gold, and Platinum with escalating benefits
- **Time-Bound Memberships**: Expiration system using block heights
- **Transfer Control**: Per-pass transferability settings
- **Tier Upgrades**: Seamless membership tier upgrades
- **Benefits Tracking**: Monitor member benefit claims
- **Multi-Pass Support**: Users can hold up to 10 concurrent passes
- **NFT Standard**: Implements Clarity NFT trait for compatibility

## Membership Tiers

| Tier | Monthly Credits | Discount | Exclusive Access |
|------|----------------|----------|------------------|
| **Bronze** (u1) | 10 | 5% | ✗ |
| **Silver** (u2) | 25 | 10% | ✗ |
| **Gold** (u3) | 50 | 15% | ✓ |
| **Platinum** (u4) | 100 | 25% | ✓ |

## Use Cases

- **Fitness Centers**: Monthly gym memberships with different access levels
- **Co-working Spaces**: Hot desk, dedicated desk, and private office tiers
- **Content Platforms**: Basic, Pro, and Premium subscription NFTs
- **Event Access**: General admission, VIP, and backstage passes
- **Loyalty Programs**: Tiered customer rewards with exclusive benefits
- **Golf Clubs**: Standard, Premium, and Lifetime memberships

## Contract Functions

### Public Functions

#### `mint-pass`
Mints a new membership pass for a recipient.

**Parameters:**
- `recipient` (principal): Address receiving the pass
- `tier` (uint): Membership tier (1-4)
- `duration` (uint): Validity period in blocks
- `transferable` (bool): Whether pass can be transferred

**Returns:** Pass ID (uint)

**Restrictions:** Only contract owner

**Example:**
```clarity
;; Mint a Gold tier pass valid for ~1 year, non-transferable
(contract-call? .access-pass mint-pass
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
    u3        ;; Gold tier
    u52560    ;; ~1 year (assuming 10min blocks)
    false     ;; non-transferable
)
```

#### `transfer-pass`
Transfers a pass to another user (if transferable and not expired).

**Parameters:**
- `pass-id` (uint): The pass to transfer
- `sender` (principal): Current owner
- `recipient` (principal): New owner

**Returns:** Success boolean

**Restrictions:** Only pass owner, pass must be transferable and active

#### `upgrade-tier`
Upgrades a member's tier to a higher level.

**Parameters:**
- `pass-id` (uint): The pass to upgrade
- `new-tier` (uint): New tier level (must be higher)

**Returns:** Success boolean

**Restrictions:** Only contract owner, new tier must be higher

#### `extend-expiration`
Extends the expiration date of a membership pass.

**Parameters:**
- `pass-id` (uint): The pass to extend
- `additional-blocks` (uint): Blocks to add to expiration

**Returns:** Success boolean

**Restrictions:** Only contract owner

#### `claim-benefit`
Allows pass holders to claim their membership benefits.

**Parameters:**
- `pass-id` (uint): The pass claiming benefits

**Returns:** Total benefits claimed (uint)

**Restrictions:** Only pass owner, pass must be active

### Read-Only Functions

#### `get-pass-metadata`
Retrieves complete metadata for a pass.

**Parameters:**
- `pass-id` (uint)

**Returns:** Pass metadata object

```clarity
{
    owner: principal,
    tier: uint,
    issued-at: uint,
    expires-at: uint,
    transferable: bool,
    benefits-claimed: uint
}
```

#### `get-tier-benefits`
Retrieves benefits configuration for a tier.

**Parameters:**
- `tier` (uint): Tier level (1-4)

**Returns:** Tier benefits object

```clarity
{
    name: (string-ascii 32),
    monthly-credits: uint,
    discount-percentage: uint,
    exclusive-access: bool
}
```

#### `get-user-passes`
Lists all pass IDs owned by a user.

**Parameters:**
- `user` (principal)

**Returns:** List of pass IDs (up to 10)

#### `is-pass-active`
Checks if a pass is currently valid (not expired).

**Parameters:**
- `pass-id` (uint)

**Returns:** Boolean indicating active status

#### `get-pass-owner`
Gets the current owner of a pass.

**Parameters:**
- `pass-id` (uint)

**Returns:** Owner principal (optional)

#### `get-last-token-id`
Returns the total number of passes minted.

**Returns:** Last token ID (uint)

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u200 | err-owner-only | Caller is not contract owner |
| u201 | err-not-found | Pass ID doesn't exist |
| u202 | err-already-exists | Resource already exists |
| u203 | err-unauthorized | Unauthorized action |
| u204 | err-expired | Pass has expired |
| u205 | err-invalid-tier | Invalid tier specified |
| u206 | err-transfer-failed | NFT transfer failed |

## Block Height Calculations

Assuming ~10 minute block times on Stacks:

- **1 Day**: ~144 blocks
- **1 Week**: ~1,008 blocks
- **1 Month**: ~4,320 blocks
- **1 Year**: ~52,560 blocks

**Example durations:**
```clarity
;; Weekly pass
u1008

;; Monthly pass
u4320

;; Annual pass
u52560

;; Lifetime (10 years)
u525600
```

## Security Considerations

- **Owner Control**: Only contract deployer can mint, upgrade, and extend passes
- **Transfer Protection**: Non-transferable passes cannot be moved
- **Expiration Enforcement**: Expired passes cannot be transferred or used for benefits
- **NFT Standard Compliance**: Uses Clarity's native NFT functionality
- **Multi-Pass Limit**: Maximum 10 passes per user prevents spam

## Integration Example

```clarity
;; Check if user has active Gold or Platinum membership
(define-private (has-premium-access (user principal))
    (match (contract-call? .access-pass get-user-passes user)
        passes (check-passes-for-premium passes)
        false
    )
)

;; Verify pass and grant access
(define-public (access-exclusive-feature (pass-id uint))
    (let
        (
            (metadata (unwrap! (contract-call? .access-pass get-pass-metadata pass-id) err-not-found))
            (is-active (unwrap! (contract-call? .access-pass is-pass-active pass-id) err-not-found))
        )
        (asserts! is-active err-expired)
        (asserts! (>= (get tier metadata) u3) err-unauthorized)  ;; Gold or Platinum only
        ;; Grant access logic here
        (ok true)
    )
)
```

## Roadmap

Future enhancements could include:
- Automatic renewal functionality
- Family/group pass options
- Referral rewards system
- Dynamic tier benefits based on usage
- Integration with payment contracts
- Pause/resume membership feature