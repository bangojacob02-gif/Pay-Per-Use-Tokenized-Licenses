# 🚀 Pay-Per-Use Tokenized Licenses

## 💡 Overview

A revolutionary Clarity smart contract that enables **pay-per-use licensing** for digital tools and software. Users unlock tools on-demand and pay only for the time they actually use! ⏰

## ✨ Features

- 🎫 **Create Licenses**: Platform owners can create tokenized licenses for tools/software
- 💰 **Hourly Pricing**: Set flexible pricing per hour of usage
- ⏳ **Time-Based Access**: Purchase access for specific durations
- 📊 **Usage Tracking**: Monitor real-time usage and revenue analytics
- 🔒 **Access Control**: Automatic expiration and license validation
- 💸 **Revenue Management**: Built-in platform fee system and earnings withdrawal

## 🛠️ Core Functions

### For License Creators (Platform Owners)

```clarity
;; Create a new software license
(create-license "Photoshop Pro" u1000 u168) ;; $10/hour, max 168 hours (1 week)

;; Toggle license availability
(toggle-license u1)

;; Update platform fee (5% default)
(update-platform-fee u3)

;; Withdraw earnings
(withdraw-earnings u50000)
```

### For Users

```clarity
;; Purchase 24 hours of access to license #1
(purchase-license u1 u24)

;; Use the licensed tool (tracks usage)
(use-license u1)

;; Check if license is still valid
(is-license-valid 'SP1234... u1)
```

## 📖 Usage Instructions

### 1️⃣ Deploy the Contract
Deploy the contract using Clarinet to your chosen Stacks network.

### 2️⃣ Create Licenses
As the contract owner, create licenses for your software tools:
- Set a descriptive name (max 50 characters)
- Define price per hour in microSTX
- Set maximum purchase duration

### 3️⃣ Users Purchase Access
Users can purchase time-based access by:
- Paying STX tokens for desired hours
- Access automatically expires after purchased time
- Can extend existing licenses

### 4️⃣ Track Usage
- Every tool usage increments the usage counter
- Licenses automatically expire based on block height
- View comprehensive analytics and revenue stats

## 🎯 Read-Only Functions

```clarity
;; Get license details
(get-license u1)

;; Check user's subscription status
(get-user-subscription 'SP1234... u1)

;; View license analytics
(get-license-stats u1)

;; Get remaining access time
(get-remaining-time 'SP1234... u1)
```

## ⚡ Quick Start

1. **Clone & Setup**
   ```bash
   git clone <repo-url>
   cd Pay-Per-Use-Tokenized-Licenses
   clarinet console
   ```

2. **Create Your First License**
   ```clarity
   (contract-call? .Pay-Per-Use-Tokenized-Licenses create-license "AI Assistant" u500 u720)
   ```

3. **Purchase Access**
   ```clarity
   (contract-call? .Pay-Per-Use-Tokenized-Licenses purchase-license u1 u8)
   ```

## 🔧 Configuration

- **Block Time**: ~10 minutes per block
- **Hour Calculation**: 144 blocks = 1 hour
- **Platform Fee**: 5% (configurable)
- **Max License Name**: 50 ASCII characters

## 💼 Business Model

Perfect for:
- 🛠️ **SaaS Platforms**: Offer flexible, usage-based pricing
- 🎨 **Creative Tools**: Let users pay only when creating
- 🤖 **AI Services**: Charge per computation/query
- 📱 **Mobile Apps**: Premium features on-demand
- 🎮 **Gaming**: Unlock game modes temporarily

## 📊 Analytics Dashboard

Track key metrics:
- Total users per license
- Revenue generated
- Hours of usage
- License performance

## 🔐 Security Features

- Owner-only administrative functions
- Automatic license expiration
- Secure STX token transfers
- Input validation and error handling

---

*Built with ❤️ on Stacks blockchain using Clarity smart contracts*
