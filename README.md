# Time Capsule 🕰️

**A Decentralized Time-Locked Digital Storage Platform on Stacks**

Time Capsule is a revolutionary Clarity smart contract that enables users to lock digital content, messages, and assets with future unlock conditions. Perfect for inheritance planning, time-based commitments, digital legacies, and creating verifiable future revelations.

## ✨ Features

### Core Time-Locking
- **Future Unlock Conditions**: Lock content until specific block heights
- **Cryptographic Security**: SHA-256 content hashing for integrity
- **Multi-Beneficiary Support**: Different creators and beneficiaries
- **Asset Locking**: Lock STX tokens alongside digital content

### Advanced Inheritance System
- **Primary & Secondary Heirs**: Redundant inheritance options
- **Inheritance Delays**: Additional time locks for inheritance claims
- **Automatic Transfers**: Smart contract handles asset distribution
- **Claim Verification**: Secure heir verification system

### Economic Model
- **Dynamic Pricing**: Storage fees based on duration and content size
- **Platform Treasury**: Sustainable fee collection model
- **Extension System**: Extend unlock times with additional fees
- **Locked Asset Interest**: Assets remain secure until unlock

### Analytics & Tracking
- **User Statistics**: Track created, unlocked, and inherited capsules
- **Category Analytics**: Monitor different capsule types
- **Access Logging**: Complete audit trail of interactions
- **Platform Metrics**: Real-time platform usage data

## 🚀 Getting Started

### Prerequisites
- Stacks wallet with STX tokens
- Content to store (hashed with SHA-256)
- Beneficiary address for inheritance

### Basic Usage

#### Creating a Time Capsule
```clarity
(contract-call? .time-capsule create-capsule
  'SP1...BENEFICIARY     ;; Beneficiary principal
  u52560                 ;; ~1 year unlock delay  
  content-hash           ;; SHA-256 hash of content
  "My Future Message"    ;; Title
  u"Dear future self..." ;; Description
  u5000000              ;; 5 STX locked amount
  "personal"            ;; Category
  u"Full message content" ;; Metadata
)
```

#### Setting Inheritance
```clarity
(contract-call? .time-capsule set-inheritance
  u1                    ;; Capsule ID
  'SP1...PRIMARY-HEIR   ;; Primary heir
  (some 'SP2...SECONDARY-HEIR) ;; Optional secondary
  u26280                ;; Additional inheritance delay
)
```

#### Unlocking a Capsule
```clarity
(contract-call? .time-capsule unlock-capsule u1)
```

## 📊 Data Architecture

### Capsule Structure
```clarity
{
  creator: principal,
  beneficiary: principal,
  unlock-block: uint,
  creation-block: uint,
  content-hash: (buff 32),
  title: (string-ascii 100),
  description: (string-utf8 500),
  locked-amount: uint,
  storage-fee-paid: uint,
  is-unlocked: bool,
  unlock-timestamp: (optional uint),
  capsule-type: (string-ascii 20),
  access-count: uint,
  metadata: (string-utf8 1000)
}
```

### Inheritance System
```clarity
{
  primary-heir: principal,
  secondary-heir: (optional principal),
  inheritance-delay: uint,
  inheritance-claimed: bool,
  inheritance-claim-block: (optional uint)
}
```

## 💰 Economics

### Dynamic Fee Structure
- **Base Storage Fee**: 0.5 STX per capsule
- **Duration Multiplier**: 2x for locks > 1 year
- **Size Multiplier**: 2x for content > 1000 characters
- **Extension Fees**: Proportional to additional time

### Revenue Model
- Platform collects storage fees
- Locked assets remain in escrow
- Treasury withdrawal by contract owner
- Sustainable long-term operations

## 🔒 Security Features

### Access Control
- **Creator Rights**: Full control before unlock
- **Beneficiary Rights**: Access after unlock time
- **Heir Rights**: Inheritance claims with delays
- **Owner Rights**: Platform administration

### Validation System
- Comprehensive input validation
- Block height verification
- Principal authorization checks
- Amount and fee validation

### Anti-Fraud Measures
- Inheritance delay prevents quick grabs
- Secondary heir system for redundancy
- Access logging for audit trails
- Emergency pause functionality

## 🎯 Use Cases

### Personal Applications
- **Digital Inheritance**: Pass on crypto assets and messages
- **Future Self Messages**: Time-delayed personal revelations
- **Achievement Goals**: Lock rewards until goal completion
- **Anniversary Surprises**: Romantic time-locked messages

### Business Applications
- **Scheduled Announcements**: Timed business reveals
- **Succession Planning**: Corporate inheritance structures
- **Time-Locked Contracts**: Delayed agreement execution
- **Performance Bonuses**: Merit-based unlock conditions

### Legal & Estate Planning
- **Will Supplements**: Digital inheritance additions
- **Trust Fund Mechanics**: Time-based asset distribution
- **Legal Document Storage**: Secure future document access
- **Witness Protection**: Delayed testimony reveals

## 🔍 Advanced Features

### Optimized Functions
- **Batch Processing**: Handle multiple capsules efficiently
- **Gas Optimization**: Minimal transaction costs
- **Storage Efficiency**: Compact data structures
- **Event Logging**: Comprehensive activity tracking

### Analytics Dashboard
- User activity monitoring
- Category trend analysis
- Platform health metrics
- Revenue tracking

### Extension Capabilities
- Unlock time extensions
- Content updates (future versions)
- Multi-signature unlocks
- Conditional unlock triggers

## 🛡️ Error Handling

### Comprehensive Error Codes (200-209)
- `ERR_UNAUTHORIZED`: Access denied
- `ERR_CAPSULE_NOT_FOUND`: Invalid capsule ID
- `ERR_CAPSULE_LOCKED`: Premature unlock attempt
- `ERR_INVALID_UNLOCK_TIME`: Invalid time parameters
- `ERR_INSUFFICIENT_PAYMENT`: Fee payment issues

### Graceful Failures
- Transaction rollback on errors
- State consistency maintenance
- User-friendly error messages
- Recovery mechanisms

## 📈 Platform Metrics

### Real-Time Statistics
- Total capsules created
- Active locked capsules
- Total value locked (TVL)
- Platform treasury size
- User engagement metrics

### Category Analytics
- Popular capsule types
- Usage trend analysis
- Duration preferences
- Geographic distribution (off-chain)

## 🔧 Administration

### Owner Functions
- `set-storage-fee()` - Update pricing
- `toggle-contract-pause()` - Emergency controls
- `withdraw-treasury()` - Revenue collection

### Monitoring Tools
- Platform health checks
- Treasury balance tracking
- User activity analysis
- Security event logging

## 🚀 Innovation Highlights

1. **First Time-Lock Platform on Stacks**: Pioneer implementation
2. **Dual Inheritance System**: Primary + secondary heir redundancy
3. **Dynamic Pricing Model**: Fair cost based on usage
4. **Complete Audit Trail**: Every action is logged and verifiable
5. **Economic Sustainability**: Self-funding through usage fees

## 📄 Technical Specifications

- **Language**: Clarity 2.0
- **Blockchain**: Stacks (STX)
- **Storage**: Optimized map structures
- **Gas Efficiency**: Sub-1000 microSTX typical transactions
- **Scalability**: Supports unlimited capsules

---

**Time Capsule** - Securing your digital legacy for the future 🔮

Perfect for inheritance planning, personal time commitments, business succession, and creating verifiable future revelations on the Stacks blockchain.
