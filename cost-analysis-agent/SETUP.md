# Guía Rápida de Configuración - deploy.sh

## 🚀 Inicio Rápido

### Opción 1: Despliegue con valores por defecto

```bash
cd cost-analysis-agent
./deploy-improved.sh
```

### Opción 2: Despliegue con parámetros personalizados

```bash
./deploy-improved.sh -s mi-stack-costos -r us-west-2
```

### Opción 3: Despliegue con archivo de configuración

```bash
# 1. Copiar el archivo de ejemplo
cp config.env.example config.env

# 2. Editar config.env con tus valores
nano config.env

# 3. Ejecutar el despliegue
./deploy-improved.sh
```

## ⚙️ Configuración

### Archivo config.env

Crea un archivo `config.env` con tu configuración:

```bash
# Nombre del stack
STACK_NAME=mi-stack-costos

# Región de AWS
REGION=us-east-1

# Modelo de Bedrock
BEDROCK_MODEL=anthropic.claude-3-sonnet-20240229-v1:0

# Nombre del agente
AGENT_NAME=MiAgenteDeCostos

# Timeout de Lambda
LAMBDA_TIMEOUT=30
```

### Parámetros de Línea de Comandos

```bash
./deploy-improved.sh [OPCIONES]

Opciones:
  -s, --stack-name NAME    Nombre del stack
  -r, --region REGION      Región de AWS
  -m, --model MODEL        Modelo de Bedrock
  -c, --config FILE        Archivo de configuración
  -h, --help               Mostrar ayuda
```

## 🌍 Regiones Disponibles para Bedrock

Bedrock está disponible en las siguientes regiones:
- `us-east-1` (Virginia del Norte) ✅ Recomendado
- `us-west-2` (Oregón)
- `eu-central-1` (Frankfurt)
- `ap-southeast-1` (Singapur)
- `ap-northeast-1` (Tokio)

## 🤖 Modelos de Bedrock Disponibles

### Claude 3 Sonnet (Recomendado)
```bash
BEDROCK_MODEL=anthropic.claude-3-sonnet-20240229-v1:0
```
- Balance entre costo y rendimiento
- Bueno para la mayoría de casos de uso

### Claude 3 Haiku (Económico)
```bash
BEDROCK_MODEL=anthropic.claude-3-haiku-20240307-v1:0
```
- Más rápido y económico
- Ideal para consultas simples

### Claude 3.5 Sonnet (Potente)
```bash
BEDROCK_MODEL=anthropic.claude-3-5-sonnet-20240620-v1:0
```
- Más potente y preciso
- Mayor costo

## 📋 Requisitos Previos

### 1. AWS CLI Instalado

```bash
# Verificar instalación
aws --version

# Instalar si es necesario (macOS)
brew install awscli

# Instalar si es necesario (Linux)
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip awscliv2.zip
sudo ./aws/install
```

### 2. Credenciales de AWS Configuradas

```bash
# Configurar credenciales
aws configure

# Verificar credenciales
aws sts get-caller-identity
```

### 3. Permisos IAM Necesarios

Tu usuario/rol de AWS necesita los siguientes permisos:
- CloudFormation (crear/actualizar stacks)
- Lambda (crear funciones)
- IAM (crear roles y políticas)
- Bedrock (crear agentes)
- Cost Explorer (acceso a la API)

### 4. Cost Explorer Habilitado

```bash
# Verificar que Cost Explorer esté habilitado
aws ce get-cost-and-usage \
  --time-period Start=2024-01-01,End=2024-01-02 \
  --granularity DAILY \
  --metrics UnblendedCost
```

Si obtienes un error, habilita Cost Explorer en:
https://console.aws.amazon.com/billing/home#/costexplorer

## 🎯 Ejemplos de Uso

### Ejemplo 1: Despliegue básico en us-east-1

```bash
./deploy-improved.sh
```

### Ejemplo 2: Despliegue en us-west-2 con Claude Haiku

```bash
./deploy-improved.sh \
  --stack-name cost-analysis-west \
  --region us-west-2 \
  --model anthropic.claude-3-haiku-20240307-v1:0
```

### Ejemplo 3: Despliegue con archivo de configuración personalizado

```bash
# Crear archivo de configuración
cat > prod-config.env << EOF
STACK_NAME=cost-analysis-production
REGION=us-east-1
BEDROCK_MODEL=anthropic.claude-3-5-sonnet-20240620-v1:0
AGENT_NAME=ProductionCostAgent
LAMBDA_TIMEOUT=60
EOF

# Desplegar
./deploy-improved.sh --config prod-config.env
```

### Ejemplo 4: Actualizar un stack existente

```bash
# El script detecta automáticamente si el stack existe
# y realiza una actualización en lugar de crear uno nuevo
./deploy-improved.sh --stack-name cost-analysis-bedrock
```

## 🔍 Verificación Post-Despliegue

### 1. Verificar el stack

```bash
aws cloudformation describe-stacks \
  --stack-name cost-analysis-bedrock \
  --query 'Stacks[0].StackStatus'
```

### 2. Obtener outputs del stack

```bash
aws cloudformation describe-stacks \
  --stack-name cost-analysis-bedrock \
  --query 'Stacks[0].Outputs'
```

### 3. Preparar el agente de Bedrock

```bash
# Obtener el ID del agente
AGENT_ID=$(aws cloudformation describe-stacks \
  --stack-name cost-analysis-bedrock \
  --query 'Stacks[0].Outputs[?OutputKey==`BedrockAgentId`].OutputValue' \
  --output text)

# Preparar el agente
aws bedrock-agent prepare-agent --agent-id $AGENT_ID
```

### 4. Probar la función Lambda

```bash
# Obtener el nombre de la función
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

## 🐛 Troubleshooting

### Error: "AWS CLI no está instalado"

```bash
# Instalar AWS CLI
brew install awscli  # macOS
# o seguir: https://aws.amazon.com/cli/
```

### Error: "No se pueden validar las credenciales"

```bash
# Configurar credenciales
aws configure

# O usar variables de entorno
export AWS_ACCESS_KEY_ID=your_key
export AWS_SECRET_ACCESS_KEY=your_secret
export AWS_DEFAULT_REGION=us-east-1
```

### Error: "Bedrock no está disponible en esta región"

```bash
# Usar una región compatible
./deploy-improved.sh --region us-east-1
```

### Error: "La plantilla no es válida"

```bash
# Verificar que el archivo existe
ls -la templates/cloudformation-template.yaml

# Validar manualmente
aws cloudformation validate-template \
  --template-body file://templates/cloudformation-template.yaml
```

### Error: "No updates are to be performed"

Esto no es un error. Significa que el stack ya está actualizado.

### Error: Stack en estado ROLLBACK_COMPLETE

```bash
# Eliminar el stack fallido
aws cloudformation delete-stack --stack-name cost-analysis-bedrock

# Esperar a que se elimine
aws cloudformation wait stack-delete-complete --stack-name cost-analysis-bedrock

# Intentar de nuevo
./deploy-improved.sh
```

## 🗑️ Eliminar el Stack

```bash
# Eliminar el stack
aws cloudformation delete-stack \
  --stack-name cost-analysis-bedrock \
  --region us-east-1

# Esperar a que se complete
aws cloudformation wait stack-delete-complete \
  --stack-name cost-analysis-bedrock \
  --region us-east-1
```

## 📊 Monitoreo

### Ver logs de despliegue

```bash
# Ver eventos del stack
aws cloudformation describe-stack-events \
  --stack-name cost-analysis-bedrock \
  --max-items 20
```

### Ver logs de Lambda

```bash
# Obtener nombre de la función
LAMBDA_NAME=$(aws cloudformation describe-stacks \
  --stack-name cost-analysis-bedrock \
  --query 'Stacks[0].Outputs[?OutputKey==`LambdaFunctionName`].OutputValue' \
  --output text)

# Ver logs en tiempo real
aws logs tail /aws/lambda/$LAMBDA_NAME --follow
```

## 💡 Tips

1. **Usa config.env para proyectos**: Mantén diferentes archivos de configuración para dev, staging y prod
2. **Verifica la región**: Asegúrate de que Bedrock esté disponible en tu región
3. **Revisa los costos**: Bedrock y Cost Explorer tienen costos asociados
4. **Prepara el agente**: No olvides ejecutar `prepare-agent` después del despliegue
5. **Usa el Makefile**: Para comandos más simples, usa `make deploy`

## 📚 Recursos Adicionales

- [Documentación de CloudFormation](https://docs.aws.amazon.com/cloudformation/)
- [Documentación de Bedrock](https://docs.aws.amazon.com/bedrock/)
- [Documentación de Cost Explorer](https://docs.aws.amazon.com/cost-management/)
- [AWS CLI Reference](https://docs.aws.amazon.com/cli/)
