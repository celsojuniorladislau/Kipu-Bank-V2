# KipuBankV2 - Guia de Implantação Completo

## 📋 Pré-requisitos

- [ ] Git instalado
- [ ] Foundry instalado
- [ ] MetaMask configurada com Sepolia
- [ ] ETH de teste na Sepolia (use faucets)
- [ ] Conta no Etherscan para API key

## 🚀 Passo 1: Criar Novo Repositório

```bash
# 1. Crie um novo repositório no GitHub chamado "KipuBankV2"
# 2. Clone localmente
git clone https://github.com/celsojuniorladislau/KipuBankV2.git
cd KipuBankV2

# 3. Inicialize o projeto Foundry
forge init --force

# 4. Instale as dependências
forge install OpenZeppelin/openzeppelin-contracts
forge install smartcontractkit/chainlink
```

## 📁 Passo 2: Estrutura de Arquivos

Crie a seguinte estrutura:

```
KipuBankV2/
├── src/
│   └── KipuBankV2.sol          # Contrato principal
├── script/
│   └── Deploy.s.sol             # Script de deploy
├── test/
│   └── KipuBankV2.t.sol        # Testes
├── .env                         # Variáveis de ambiente (NÃO COMMITAR)
├── .gitignore                   # Ignorar arquivos sensíveis
├── foundry.toml                 # Configuração do Foundry
└── README.md                    # Documentação
```

## 📝 Passo 3: Configurar Arquivos

### 3.1. Criar `.env`

```bash
# Crie o arquivo .env
touch .env

# Adicione as seguintes variáveis:
```

```env
# Network RPC URLs
SEPOLIA_RPC_URL=https://sepolia.infura.io/v3/YOUR_INFURA_PROJECT_ID

# Your private key (NEVER commit this!)
PRIVATE_KEY=your_metamask_private_key_here

# Etherscan API Key for verification
ETHERSCAN_API_KEY=your_etherscan_api_key_here

# Chainlink Price Feed (Sepolia ETH/USD)
ETH_USD_PRICE_FEED=0x694AA1769357215DE4FAC081bf1f309aDC325306

# Bank Cap in USD (with 6 decimals) - $1,000,000
BANK_CAP_USD=1000000000000
```

### 3.2. Atualizar `.gitignore`

```bash
# Adicione ao .gitignore
echo ".env" >> .gitignore
echo "broadcast/" >> .gitignore
echo "cache/" >> .gitignore
echo "out/" >> .gitignore
```

### 3.3. Configurar `foundry.toml`

```toml
[profile.default]
src = "src"
out = "out"
libs = ["lib"]
remappings = [
    "@openzeppelin/=lib/openzeppelin-contracts/",
    "@chainlink/=lib/chainlink/"
]
optimizer = true
optimizer_runs = 200
via_ir = true

[rpc_endpoints]
sepolia = "${SEPOLIA_RPC_URL}"

[etherscan]
sepolia = { key = "${ETHERSCAN_API_KEY}" }
```

## 📦 Passo 4: Adicionar o Código

### 4.1. Copiar `KipuBankV2.sol`

Cole o código do contrato principal em `src/KipuBankV2.sol` (já fornecido no artifact anterior).

### 4.2. Copiar `Deploy.s.sol`

Cole o script de deploy em `script/Deploy.s.sol` (já fornecido no artifact anterior).

## 🔧 Passo 5: Compilar o Projeto

```bash
# Compilar contratos
forge build

# Se houver erros, verifique:
# - Se as dependências foram instaladas corretamente
# - Se os remappings estão corretos no foundry.toml
```

## 🧪 Passo 6: Testar Localmente (Opcional)

```bash
# Criar arquivo de teste básico
touch test/KipuBankV2.t.sol
```

Adicione um teste simples:

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

import "forge-std/Test.sol";
import "../src/KipuBankV2.sol";

contract KipuBankV2Test is Test {
    KipuBankV2 bank;
    address constant SEPOLIA_ETH_USD = 0x694AA1769357215DE4FAC081bf1f309aDC325306;
    
    function setUp() public {
        bank = new KipuBankV2(SEPOLIA_ETH_USD, 1_000_000 * 10**6);
    }
    
    function testDeployment() public {
        assertEq(bank.bankCapUsd(), 1_000_000 * 10**6);
    }
}
```

```bash
# Executar testes
forge test -vv
```

## 🚀 Passo 7: Deploy na Sepolia

### 7.1. Obter Infura Project ID

1. Acesse: https://infura.io
2. Crie uma conta gratuita
3. Crie um novo projeto
4. Copie o Project ID
5. Adicione ao `.env`: `SEPOLIA_RPC_URL=https://sepolia.infura.io/v3/SEU_PROJECT_ID`

### 7.2. Obter Etherscan API Key

1. Acesse: https://etherscan.io
2. Crie uma conta
3. Vá em "API Keys"
4. Crie uma nova API key
5. Adicione ao `.env`

### 7.3. Exportar Private Key do MetaMask

⚠️ **CUIDADO**: Nunca compartilhe sua private key!

1. Abra MetaMask
2. Clique nos 3 pontos → Account Details
3. Clique em "Export Private Key"
4. Digite sua senha
5. Copie a private key
6. Adicione ao `.env`

### 7.4. Fazer o Deploy

```bash
# Carregar variáveis de ambiente
source .env

# Fazer deploy com verificação automática
forge script script/Deploy.s.sol:DeployKipuBankV2 \
  --rpc-url $SEPOLIA_RPC_URL \
  --broadcast \
  --verify \
  -vvvv
```

### 7.5. Salvar o Endereço do Contrato

Após o deploy, você verá algo assim:

```
====================================
Deployment Successful!
====================================
Contract Address: 0x123abc456def789...
Deployer: 0xYourAddress...
====================================
```

**COPIE E SALVE** o endereço do contrato!

## ✅ Passo 8: Verificar no Etherscan

1. Acesse: https://sepolia.etherscan.io
2. Cole o endereço do contrato
3. Verifique se aparece um ✅ verde ao lado de "Contract"
4. Clique na aba "Contract" → "Read Contract" / "Write Contract"

## 📝 Passo 9: Atualizar o README

No arquivo `README.md`, atualize:

```markdown
**Deployed Contract (Sepolia Testnet):**  
`0xSEU_ENDERECO_AQUI`

**Verified on Etherscan:**  
[View on Sepolia Etherscan](https://sepolia.etherscan.io/address/0xSEU_ENDERECO_AQUI)
```

## 🔄 Passo 10: Commit e Push para GitHub

```bash
# Adicionar todos os arquivos (exceto .env que está no .gitignore)
git add .

# Fazer commit
git commit -m "Deploy KipuBankV2 to Sepolia testnet"

# Push para GitHub
git push origin main
```

## 🎯 Passo 11: Testar o Contrato no Remix

### 11.1. Carregar no Remix

1. Abra: https://remix.ethereum.org
2. Vá em "Deploy & Run Transactions"
3. Environment: "Injected Provider - MetaMask"
4. Mude para rede Sepolia no MetaMask
5. Em "At Address", cole o endereço do seu contrato
6. Clique em "At Address"

### 11.2. Testar Deposit

```solidity
// 1. No campo "VALUE", coloque: 0.01 ether
// 2. Clique em "depositETH"
// 3. Confirme no MetaMask
// 4. Verifique o saldo com "getMyBalance(0x0000000000000000000000000000000000000000)"
```

### 11.3. Testar Withdrawal

```solidity
// 1. Clique em "withdrawETH"
// 2. Digite um valor em wei (ex: 5000000000000000 = 0.005 ETH)
// 3. Confirme no MetaMask
```

## 📊 Passo 12: Documentar Melhorias

No README, adicione uma seção explicando suas melhorias:

```markdown
## Key Improvements Made

1. **Access Control**: Implemented OpenZeppelin's AccessControl for role-based permissions
2. **Multi-Token Support**: Extended to support ERC-20 tokens alongside native ETH
3. **Oracle Integration**: Integrated Chainlink price feeds for real-time USD conversion
4. **Enhanced Security**: Added ReentrancyGuard and followed Checks-Effects-Interactions pattern
5. **Decimal Conversion**: Implemented system to handle tokens with different decimal places
6. **USD Accounting**: Unified accounting in 6-decimal USD format (USDC standard)
7. **Comprehensive Events**: Added detailed events with USD values for better tracking
8. **Custom Errors**: Implemented descriptive custom errors for better debugging
```

## ✅ Checklist Final

- [ ] Contrato compilado sem erros
- [ ] Deploy realizado com sucesso na Sepolia
- [ ] Contrato verificado no Etherscan (✅ verde)
- [ ] README.md atualizado com endereço do contrato
- [ ] Código commitado e pushed para GitHub
- [ ] Testado deposit e withdrawal no Remix
- [ ] `.env` NÃO foi commitado (verificar .gitignore)
- [ ] Todos os arquivos do projeto estão no repositório
- [ ] README está em inglês conforme requisitos

## 🎉 Pronto!

Seu projeto KipuBankV2 está completo e pronto para ser entregue!

**URL do Repositório:**
https://github.com/celsojuniorladislau/KipuBankV2

**Endereço do Contrato:**
`0x...` (Cole o endereço após deploy)

**Etherscan:**
https://sepolia.etherscan.io/address/0x...