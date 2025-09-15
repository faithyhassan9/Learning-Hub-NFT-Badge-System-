# 🎓 Learning Hub NFT Badge System

A decentralized learning platform that rewards educational milestones with unique NFT badges! 🏆

## 📋 Overview

The Learning Hub NFT Badge System incentivizes continuous learning by minting NFT badges when learners complete educational milestones. Track progress, earn achievements, and showcase your learning journey on the blockchain! 

## 🎯 Features

- 📚 **Milestone Tracking**: Complete up to 10 learning milestones
- 🥉 **Bronze Badge**: Earned after 3 completed milestones
- 🥈 **Silver Badge**: Earned after 5 completed milestones  
- 🥇 **Gold Badge**: Earned after 10 completed milestones
- 👥 **Learner Registration**: Simple onboarding for new users
- 📊 **Progress Monitoring**: Track completion status and eligibility
- 🔄 **Batch Operations**: Complete multiple milestones at once

## 🚀 Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testing

### Installation
```bash
git clone <repository-url>
cd learning-hub-nft-badge-system
clarinet check
```

## 💻 Usage

### 1. Register as a Learner 📝
```clarity
(contract-call? .learning-hub-nft-badge-system register-learner)
```

### 2. Complete Learning Milestones 🎯
```clarity
;; Complete a single milestone (ID 1-10)
(contract-call? .learning-hub-nft-badge-system complete-milestone u1)

;; Complete multiple milestones at once
(contract-call? .learning-hub-nft-badge-system batch-complete-milestones (list u1 u2 u3))
```

### 3. Award Badges 🏅
```clarity
;; Award bronze badge (3+ milestones)
(contract-call? .learning-hub-nft-badge-system award-bronze-badge 'ST1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE)

;; Award silver badge (5+ milestones)
(contract-call? .learning-hub-nft-badge-system award-silver-badge 'ST1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE)

;; Award gold badge (10+ milestones)
(contract-call? .learning-hub-nft-badge-system award-gold-badge 'ST1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE)
```

### 4. Check Progress 📈
```clarity
;; View user's completed milestones
(contract-call? .learning-hub-nft-badge-system get-user-milestones 'ST1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE)

;; Check badge eligibility
(contract-call? .learning-hub-nft-badge-system check-badge-eligibility 'ST1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE)

;; View earned badges
(contract-call? .learning-hub-nft-badge-system get-user-badges 'ST1HTBVD3JG9C05J7HBJTHGR0GGW7KXW28M5JS8QE)
```

## 🏗️ Contract Functions

### Read-Only Functions 📖
- `get-last-token-id`: Get the latest minted token ID
- `get-token-uri`: Retrieve token metadata URI
- `get-owner`: Check token ownership
- `get-total-learners`: View total registered learners
- `get-user-milestones`: List user's completed milestones
- `get-user-badges`: List user's earned badges
- `get-user-completed-count`: Get milestone completion count
- `get-badge-metadata`: View badge details
- `get-milestone-progress`: Check user progress
- `check-badge-eligibility`: Verify badge requirements
- `get-leaderboard`: View platform statistics

### Public Functions ✏️
- `register-learner`: Register new learner
- `complete-milestone`: Mark milestone as completed
- `award-bronze-badge`: Mint bronze badge NFT
- `award-silver-badge`: Mint silver badge NFT  
- `award-gold-badge`: Mint gold badge NFT
- `batch-complete-milestones`: Complete multiple milestones
- `transfer`: Transfer badge NFT

## 🎖️ Badge System

| Badge Type | Required Milestones | Description |
|------------|-------------------|-------------|
| 🥉 Bronze | 3+ | First achievement milestone |
| 🥈 Silver | 5+ | Intermediate learning progress |
| 🥇 Gold | 10+ | Master learner status |

## 🧪 Testing

Run the test suite:
```bash
clarinet test
```

## 📝 Error Codes

- `u100`: Owner only operation
- `u101`: Not token owner
- `u102`: Invalid badge type
- `u103`: Milestone not completed
- `u104`: Badge already earned
- `u105`: Invalid milestone

## 🤝 Contributing

1. Fork the repository
2. Create feature branch: `git checkout -b feature/amazing-feature`
3. Commit changes: `git commit -m 'Add amazing feature'`
4. Push to branch: `git push origin feature/amazing-feature`
5. Open a Pull Request

## 📄 License

This project is licensed under the MIT License.

## 🌟 Acknowledgments

Built with ❤️ using Clarity and Stacks blockchain technology.
