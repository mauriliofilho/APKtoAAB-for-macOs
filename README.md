# APK to AAB Converter - macOS Native App

Um aplicativo nativo macOS desenvolvido em Swift para converter arquivos APK (Android Package) em AAB (Android App Bundle) e assiná-los com certificado debug ou customizado.

## 🎯 Funcionalidades

Este app macOS replica todas as funcionalidades principais do app Android original:

### ✅ Implementado

1. **Conversão APK → AAB**
   - Extrai conteúdo do APK
   - Cria estrutura de Android App Bundle
   - Gera BundleConfig.json
   - Empacota como arquivo AAB

2. **Assinatura de AAB**
   - **Certificado Debug**: Usa ou gera automaticamente o debug keystore do Android (`~/.android/debug.keystore`)
   - **Certificado Customizado**: Permite selecionar seu próprio keystore (.jks, .keystore)
     - Suporta senha do keystore
     - Suporta alias da chave
     - Suporta senha da chave

3. **Interface Gráfica Intuitiva**
   - Seleção de arquivo APK de entrada
   - Escolha de local para arquivo AAB de saída
   - Opções de assinatura com validação
   - Barra de progresso durante conversão
   - Mensagens de status detalhadas

## 📋 Requisitos

### Sistema
- **macOS**: 13.0 (Ventura) ou superior
- **Xcode**: 15.0 ou superior
- **Java JDK**: Necessário para assinatura de AAB

### Instalar Java JDK

```bash
# Via Homebrew (recomendado)
brew install openjdk

# Ou baixe manualmente de:
# https://adoptium.net/temurin/releases/
```

Após instalar, configure o JAVA_HOME (opcional):

```bash
echo 'export JAVA_HOME=$(/usr/libexec/java_home)' >> ~/.zshrc
source ~/.zshrc
```

## 🚀 Como Usar

### 1. Abrir o Projeto

```bash
cd APKtoAAB-macOS/APKtoAABConverter
open APKtoAABConverter.xcodeproj
```

### 2. Compilar e Executar

1. No Xcode, selecione o target **APKtoAABConverter**
2. Escolha seu Mac como destino
3. Pressione `Cmd + R` para compilar e executar

### 3. Converter APK para AAB

#### Passo a Passo:

1. **Selecionar APK**
   - Clique em "Select APK"
   - Escolha o arquivo .apk que deseja converter

2. **Escolher Local de Saída**
   - Clique em "Choose Location"
   - Defina onde o arquivo .aab será salvo

3. **Configurar Assinatura**
   
   **Opção A: Certificado Debug (Recomendado para testes)**
   - Selecione "Debug Certificate (Android Default)"
   - O app criará automaticamente o keystore debug se necessário
   
   **Opção B: Certificado Customizado**
   - Selecione "Custom Keystore"
   - Clique em "Select" para escolher seu arquivo .jks/.keystore
   - Preencha:
     - **Keystore Password**: Senha do arquivo keystore
     - **Key Alias**: Nome do alias da chave
     - **Key Password**: Senha da chave específica

4. **Converter**
   - Clique em "Convert to AAB"
   - Aguarde o progresso (0% → 100%)
   - Uma mensagem de sucesso aparecerá quando concluído

## 🏗️ Arquitetura do Projeto

```
APKtoAABConverter/
├── APKtoAABConverter.xcodeproj/     # Projeto Xcode
└── APKtoAABConverter/
    ├── APKtoAABConverterApp.swift   # Entry point do app
    ├── ContentView.swift             # Interface SwiftUI principal
    ├── APKConverter.swift            # Lógica de conversão APK→AAB
    ├── SigningManager.swift          # Gerenciamento de assinatura
    ├── FileManager+Extensions.swift  # Utilitários de arquivo
    ├── Assets.xcassets/              # Recursos visuais
    ├── Info.plist                    # Configurações do app
    └── APKtoAABConverter.entitlements # Permissões de sandbox
```

### Componentes Principais

#### 1. **APKConverter.swift**
- Extração de APK (descompactação ZIP)
- Criação da estrutura AAB:
  - `/base/manifest/` → AndroidManifest.xml
  - `/base/dex/` → Arquivos .dex
  - `/base/res/` → Recursos
  - `/base/root/` → Assets, bibliotecas nativas
- Geração de BundleConfig.json
- Empacotamento como ZIP/AAB

#### 2. **SigningManager.swift**
- Localização de ferramentas Java (jarsigner, keytool)
- Geração automática de debug keystore
- Assinatura com jarsigner
- Verificação de assinatura

#### 3. **ContentView.swift**
- Interface SwiftUI moderna
- Gerenciamento de estado
- Validação de entrada
- Feedback visual de progresso

## 🔧 Detalhes Técnicos

### Processo de Conversão

```
1. Validação (5%)
   └─ Verificar se APK existe

2. Criação de Workspace (10%)
   └─ Diretório temporário único

3. Extração do APK (30%)
   └─ Descompactar usando unzip

4. Preparação da Estrutura AAB (50%)
   └─ Criar diretórios base/, manifest/, dex/, res/, root/

5. Criação do Base Module (65%)
   ├─ Copiar AndroidManifest.xml → manifest/
   ├─ Copiar *.dex → dex/
   ├─ Copiar res/ → res/
   ├─ Copiar lib/ → root/lib/
   ├─ Copiar assets/ → root/assets/
   └─ Copiar resources.arsc → root/

6. Geração do BundleConfig (70%)
   └─ Criar BundleConfig.pb.json com otimizações

7. Empacotamento (80%)
   └─ Comprimir estrutura como ZIP

8. Assinatura (95%)
   ├─ Debug: ~/.android/debug.keystore
   └─ Custom: Keystore fornecido pelo usuário

9. Verificação (100%)
   └─ Validar assinatura com jarsigner -verify
```

### Formato do BundleConfig.json

```json
{
  "bundletool": {
    "version": "1.15.6"
  },
  "optimizations": {
    "splitsConfig": {
      "splitDimension": [
        { "value": "ABI", "negate": false },
        { "value": "SCREEN_DENSITY", "negate": false },
        { "value": "LANGUAGE", "negate": false }
      ]
    },
    "uncompressNativeLibraries": {
      "enabled": true
    }
  },
  "compression": {
    "uncompressedGlob": ["**.so", "**.dex"]
  }
}
```

## 🔐 Assinatura de Certificados

### Debug Certificate
- **Localização**: `~/.android/debug.keystore`
- **Alias**: `androiddebugkey`
- **Passwords**: `android` (keystore e key)
- **Validade**: 10,000 dias
- **Uso**: Apenas para desenvolvimento/teste

### Custom Certificate

Para criar seu próprio keystore:

```bash
keytool -genkeypair \
  -v \
  -keystore my-release-key.keystore \
  -alias my-key-alias \
  -keyalg RSA \
  -keysize 2048 \
  -validity 10000 \
  -storepass MyStorePassword \
  -keypass MyKeyPassword \
  -dname "CN=My Name, O=My Company, C=BR"
```

## 🐛 Solução de Problemas

### Erro: "jarsigner not found"

**Solução**:
```bash
# Instalar Java JDK
brew install openjdk

# Verificar instalação
which jarsigner
java -version
```

### Erro: "Failed to extract APK"

**Possíveis causas**:
- APK corrompido
- Permissões insuficientes
- Espaço em disco insuficiente

**Solução**: Verifique se o APK é válido e abre no Android Studio

### Erro: "Signing failed"

**Possíveis causas**:
- Senha do keystore incorreta
- Alias não existe no keystore
- Keystore corrompido

**Solução**: Verifique suas credenciais:
```bash
keytool -list -v -keystore /path/to/keystore
```

### Erro: "Permission denied"

O app usa App Sandbox do macOS. Certifique-se de:
1. Selecionar arquivos através dos diálogos do app
2. Não tentar acessar diretórios restritos

## 📦 Distribuição

### Criar Build de Release

1. No Xcode, selecione **Product → Archive**
2. Após arquivar, clique em **Distribute App**
3. Escolha **Copy App** ou **Developer ID**
4. Siga as instruções para assinatura de código

### Requisitos de Assinatura

Para distribuir fora da Mac App Store:
- Developer ID Application certificate
- Notarização pela Apple (recomendado)

## 🔄 Comparação com App Android Original

| Funcionalidade | Android App | macOS App | Status |
|---|---|---|---|
| Converter APK → AAB | ✅ | ✅ | ✅ Implementado |
| Converter APKS → AAB | ✅ | ⚠️ | 🔄 Planejado |
| Assinatura Debug | ✅ | ✅ | ✅ Implementado |
| Assinatura Custom | ✅ | ✅ | ✅ Implementado |
| Seleção de Arquivos | ✅ | ✅ | ✅ Implementado |
| Interface Gráfica | ✅ | ✅ | ✅ Implementado |
| Barra de Progresso | ✅ | ✅ | ✅ Implementado |
| Validação de Keystore | ✅ | ✅ | ✅ Implementado |

## 🛠️ Desenvolvimento

### Adicionar Funcionalidades

#### Suporte para APKS (APK Set)

Para adicionar suporte a arquivos .apks (múltiplos APKs):

1. Modificar `extractAPK` em `APKConverter.swift`:
```swift
private func extractAPKS(_ apksPath: String, to destination: String) async throws {
    // Extrair arquivo .apks (ZIP com múltiplos APKs)
    // Processar cada APK individualmente
    // Combinar em um único AAB
}
```

2. Atualizar UI em `ContentView.swift` para aceitar .apks

### Adicionar Logs Detalhados

```swift
// Em APKConverter.swift
private func log(_ message: String) {
    print("[APKConverter] \(message)")
    await updateStatus(message)
}
```

## 📄 Licença

Este projeto é uma implementação de código aberto baseada na funcionalidade de conversão APK→AAB.

## 🤝 Contribuições

Contribuições são bem-vindas! Áreas para melhorias:
- Suporte para APKS (APK Set)
- Otimização de performance
- Testes unitários
- Interface melhorada
- Localização (i18n)

## 📧 Suporte

Para problemas ou dúvidas, abra uma issue no repositório.

---

**Desenvolvido com ❤️ em Swift para macOS**
