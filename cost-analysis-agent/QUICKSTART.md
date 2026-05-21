# 🚀 Guía de Inicio Rápido

## Despliegue en 3 Pasos

### Paso 1: Configurar Credenciales AWS

```bash
# Si aún no tienes credenciales configuradas
aws configure

# Verificar que funcionan
aws sts get-caller-identity
```

### Paso 2: Configurar el Despliegue

```bash
# Opción A: Usar valores por defecto (más rápido)
cd cost-analysis-agent
./deploy-improved.sh

# Opción B: Personalizar configuración
cp config.env.example config.env
nano config.env  # Edita los valores
./deploy-improved.sh
```

### Paso 3: Probar el Despliegue

```bash
./test-deployment.sh
```

## ✅ Verificación Rápida

```bash
# Ver el estado del stack
aws cloudformation describe-stacks \
  --stack-name cost-analysis-bedrock \
  --query 'Stacks[0].StackStatus'

# Debería mostrar: CREATE_COMPLETE o UPDATE_COMPLETE
```

## 🎯 Próximos Pasos

### 1. Preparar el Agente de Bedrock

```bash
# Obtener el ID del agente
AGENT_ID=$(aws cloudformation describe-stacks \
  --stack-name cost-analysis-bedrock \
  --query 'Stacks[0].Outputs[?OutputKey==`BedrockAgentId`].OutputValue' \
  --output text)

# Preparar el agente
aws bedrock-agent prepare-agent --agent-id $AGENT_ID
```

### 2. Probar la Lambda

```bash
# Obtener nombre de la función
LAMBDA_NAME=$(aws cloudformation describe-stacks \
  --stack-name cost-analysis-bedrock \
  --query 'Stacks[0].Outputs[?OutputKey==`LambdaFunctionName`].OutputValue' \
  --output text)

# Invocar la función
aws lambda invoke \
  --function-name $LAMBDA_NAME \
  --payload '{"apiPath":"/costs","parameters":[{"name":"days","value":"30"}]}' \
  response.json

# Ver respuesta
cat response.json | jq '.'
```

### 3. Usar el Agente

```bash
# Obtener IDs
AGENT_ID=$(aws cloudformation describe-stacks \
  --stack-name cost-analysis-bedrock \
  --query 'Stacks[0].Outputs[?OutputKey==`BedrockAgentId`].OutputValue' \
  --output text)

AGENT_ALIAS_ID=$(aws cloudformation describe-stacks \
  --stack-name cost-analysis-bedrock \
  --query 'Stacks[0].Outputs[?OutputKey==`BedrockAgentAliasId`].OutputValue' \
  --output text)

# Invocar el agente
aws bedrock-agent-runtime invoke-agent \
  --agent-id $AGENT_ID \
  --agent-alias-id $AGENT_ALIAS_ID \
  --session-id test-session \
  --input-text "¿Cuáles son mis costos del último mes?"
```

## 📚 Documentación Completa

- **[SETUP.md](SETUP.md)** - Configuración detallada
- **[DEPLOYMENT.md](DEPLOYMENT.md)** - Guía de despliegue completa
- **[EXAMPLES.md](EXAMPLES.md)** - Ejemplos de uso
- **[SCRIPTS.md](SCRIPTS.md)** - Documentación de scripts

## 🆘 Ayuda Rápida

### Problema: "AWS CLI no encontrado"
```bash
# macOS
brew install awscli

# Linux
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip awscliv2.zip
sudo ./aws/install
```

### Problema: "Credenciales inválidas"
```bash
aws configure
# Ingresa tu Access Key ID y Secret Access Key
```

### Problema: "Bedrock no disponible"
```bash
# Usa una región compatible
./deploy-improved.sh --region us-east-1
```

### Problema: "Cost Explorer no habilitado"
Visita: https://console.aws.amazon.com/billing/home#/costexplorer

## 🎓 Comandos Útiles

```bash
# Ver logs en tiempo real
aws logs tail /aws/lambda/cost-analysis-bedrock-CostExplorer --follow

# Ver outputs del stack
aws cloudformation describe-stacks \
  --stack-name cost-analysis-bedrock \
  --query 'Stacks[0].Outputs'

# Eliminar el stack
aws cloudformation delete-stack --stack-name cost-analysis-bedrock

# Actualizar el stack
./deploy-improved.sh
```

## 💰 Costos Estimados

- **Lambda**: ~$0.20/millón de invocaciones
- **Bedrock**: Variable según modelo y uso
- **Cost Explorer API**: Primeras 100 llamadas gratis/mes
- **CloudWatch Logs**: ~$0.50/GB

## ✨ Tips

1. Usa `config.env` para personalizar
2. Ejecuta `test-deployment.sh` después de desplegar
3. Revisa los logs en CloudWatch
4. Prepara el agente antes de usarlo
5. Monitorea los costos regularmente

---

**¿Necesitas más ayuda?** Consulta la documentación completa en los archivos MD.
