# Despliegue con CloudFormation

Esta guía explica cómo desplegar el stack completo de análisis de costos con Bedrock Agent usando CloudFormation.

## 📋 Requisitos Previos

1. **AWS CLI** instalado y configurado
2. **Permisos IAM** necesarios:
   - CloudFormation (crear/actualizar stacks)
   - Lambda (crear funciones)
   - IAM (crear roles y políticas)
   - Bedrock (crear agentes)
   - Cost Explorer (habilitado en la cuenta)

3. **Acceso a Bedrock** en la región de despliegue
4. **Modelo de Bedrock** habilitado (Claude 3 Sonnet por defecto)

## 🚀 Despliegue Rápido

### Opción 1: Usando el script de despliegue

```bash
chmod +x deploy.sh
./deploy.sh [STACK_NAME] [REGION] [BEDROCK_MODEL]
```

Ejemplos:
```bash
# Despliegue con valores por defecto
./deploy.sh

# Despliegue personalizado
./deploy.sh my-cost-stack us-west-2 anthropic.claude-3-haiku-20240307-v1:0
```

### Opción 2: Usando AWS CLI directamente

```bash
aws cloudformation create-stack \
  --stack-name cost-analysis-bedrock \
  --template-body file://cloudformation-template.yaml \
  --parameters \
    ParameterKey=BedrockModelId,ParameterValue=anthropic.claude-3-sonnet-20240229-v1:0 \
    ParameterKey=AgentName,ParameterValue=CostAnalysisAgent \
    ParameterKey=LambdaTimeout,ParameterValue=30 \
  --capabilities CAPABILITY_NAMED_IAM \
  --region us-east-1
```

### Opción 3: Usando la consola de AWS

1. Ve a CloudFormation en la consola de AWS
2. Clic en "Create stack"
3. Sube el archivo `cloudformation-template.yaml`
4. Configura los parámetros
5. Marca la casilla "I acknowledge that AWS CloudFormation might create IAM resources"
6. Clic en "Create stack"

## 📦 Recursos Creados

El stack crea los siguientes recursos:

### 1. IAM Roles
- **LambdaExecutionRole**: Rol para la función Lambda
  - Permisos: Cost Explorer (GetCostAndUsage, GetCostForecast)
  - CloudWatch Logs
  
- **BedrockAgentRole**: Rol para el agente de Bedrock
  - Permisos: Invocar modelo de Bedrock
  - Invocar función Lambda

### 2. Lambda Function
- **CostExplorerLambda**: Función que consulta Cost Explorer
  - Runtime: Python 3.11
  - Timeout: 30 segundos (configurable)
  - Memory: 256 MB
  - Código inline incluido

### 3. Bedrock Agent
- **CostAnalysisAgent**: Agente de Bedrock configurado
  - Modelo: Claude 3 Sonnet (configurable)
  - Action Group con 3 endpoints
  - Instrucciones personalizadas en español

### 4. Bedrock Agent Alias
- **AgentAlias**: Alias de producción para el agente

## ⚙️ Parámetros de CloudFormation

| Parámetro | Descripción | Valor por Defecto | Valores Permitidos |
|-----------|-------------|-------------------|-------------------|
| BedrockModelId | ID del modelo de Bedrock | claude-3-sonnet | claude-3-sonnet, claude-3-haiku, claude-3.5-sonnet |
| AgentName | Nombre del agente | CostAnalysisAgent | Cualquier string |
| LambdaTimeout | Timeout de Lambda (segundos) | 30 | 10-900 |

## 🔍 Verificar el Despliegue

### 1. Verificar el stack
```bash
aws cloudformation describe-stacks \
  --stack-name cost-analysis-bedrock \
  --query 'Stacks[0].StackStatus'
```

### 2. Obtener outputs
```bash
aws cloudformation describe-stacks \
  --stack-name cost-analysis-bedrock \
  --query 'Stacks[0].Outputs'
```

### 3. Probar la función Lambda
```bash
aws lambda invoke \
  --function-name cost-analysis-bedrock-CostExplorer \
  --payload '{"apiPath":"/costs","parameters":[{"name":"days","value":"30"}]}' \
  response.json

cat response.json
```

### 4. Preparar el agente de Bedrock
```bash
# Obtener el ID del agente
AGENT_ID=$(aws cloudformation describe-stacks \
  --stack-name cost-analysis-bedrock \
  --query 'Stacks[0].Outputs[?OutputKey==`BedrockAgentId`].OutputValue' \
  --output text)

# Preparar el agente
aws bedrock-agent prepare-agent --agent-id $AGENT_ID
```

## 🧪 Probar el Agente

Una vez desplegado y preparado, puedes probar el agente:

```bash
# Obtener IDs necesarios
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
  --session-id test-session-1 \
  --input-text "¿Cuáles son mis costos de AWS del último mes?"
```

## 🔄 Actualizar el Stack

Para actualizar el stack con cambios:

```bash
aws cloudformation update-stack \
  --stack-name cost-analysis-bedrock \
  --template-body file://cloudformation-template.yaml \
  --parameters \
    ParameterKey=BedrockModelId,UsePreviousValue=true \
    ParameterKey=AgentName,UsePreviousValue=true \
    ParameterKey=LambdaTimeout,ParameterValue=60 \
  --capabilities CAPABILITY_NAMED_IAM
```

O simplemente ejecuta el script de nuevo:
```bash
./deploy.sh cost-analysis-bedrock us-east-1
```

## 🗑️ Eliminar el Stack

Para eliminar todos los recursos:

```bash
aws cloudformation delete-stack \
  --stack-name cost-analysis-bedrock

# Esperar a que se complete
aws cloudformation wait stack-delete-complete \
  --stack-name cost-analysis-bedrock
```

## 🔒 Mejores Prácticas de Seguridad

El stack implementa las siguientes prácticas de seguridad:

1. **Principio de Mínimo Privilegio**
   - Roles IAM con permisos específicos
   - Sin permisos de administrador

2. **Condiciones en AssumeRole**
   - Validación de cuenta AWS
   - Validación de ARN de origen

3. **Permisos de Lambda Específicos**
   - Solo invocación desde Bedrock
   - Validación de cuenta y ARN

4. **Sin Credenciales Hardcoded**
   - Todo usa roles IAM
   - Sin access keys en el código

5. **Logging Habilitado**
   - CloudWatch Logs automático
   - Trazabilidad completa

## 📊 Monitoreo

### CloudWatch Logs
```bash
# Ver logs de Lambda
aws logs tail /aws/lambda/cost-analysis-bedrock-CostExplorer --follow
```

### Métricas de Lambda
```bash
# Ver invocaciones
aws cloudwatch get-metric-statistics \
  --namespace AWS/Lambda \
  --metric-name Invocations \
  --dimensions Name=FunctionName,Value=cost-analysis-bedrock-CostExplorer \
  --start-time $(date -u -d '1 hour ago' +%Y-%m-%dT%H:%M:%S) \
  --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
  --period 300 \
  --statistics Sum
```

## 🐛 Troubleshooting

### Error: Stack ya existe
```bash
# Actualizar en lugar de crear
./deploy.sh cost-analysis-bedrock us-east-1
```

### Error: Modelo de Bedrock no disponible
```bash
# Verificar modelos disponibles en tu región
aws bedrock list-foundation-models --region us-east-1
```

### Error: Permisos insuficientes
Asegúrate de tener los permisos necesarios listados en "Requisitos Previos"

### Error: Cost Explorer no habilitado
Habilita Cost Explorer en la consola de AWS Billing

## 💰 Costos Estimados

- **Lambda**: ~$0.20/millón de invocaciones + compute
- **Bedrock**: Según el modelo y tokens usados
- **CloudWatch Logs**: ~$0.50/GB
- **Cost Explorer API**: Primeras 100 llamadas gratis, luego $0.01/llamada

## 📚 Referencias

- [AWS CloudFormation](https://docs.aws.amazon.com/cloudformation/)
- [Amazon Bedrock Agents](https://docs.aws.amazon.com/bedrock/latest/userguide/agents.html)
- [AWS Cost Explorer API](https://docs.aws.amazon.com/cost-management/latest/APIReference/)
- [AWS Lambda](https://docs.aws.amazon.com/lambda/)
