#!/bin/bash

# Script de despliegue para el stack de análisis de costos con Bedrock

set -e

# Colores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuración
STACK_NAME="${1:-cost-analysis-bedrock}"
REGION="${2:-us-east-1}"
BEDROCK_MODEL="${3:-anthropic.claude-3-sonnet-20240229-v1:0}"

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Despliegue de Stack de Análisis de Costos${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo "Stack Name: $STACK_NAME"
echo "Region: $REGION"
echo "Bedrock Model: $BEDROCK_MODEL"
echo ""

# Validar que AWS CLI esté instalado
if ! command -v aws &> /dev/null; then
    echo -e "${RED}Error: AWS CLI no está instalado${NC}"
    exit 1
fi

# Validar credenciales de AWS
echo -e "${YELLOW}Validando credenciales de AWS...${NC}"
if ! aws sts get-caller-identity &> /dev/null; then
    echo -e "${RED}Error: No se pueden validar las credenciales de AWS${NC}"
    exit 1
fi

ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
echo -e "${GREEN}✓ Cuenta AWS: $ACCOUNT_ID${NC}"

# Buscar la plantilla de CloudFormation
TEMPLATE_PATH=""
if [ -f "cloudformation-template.yaml" ]; then
    TEMPLATE_PATH="cloudformation-template.yaml"
elif [ -f "templates/cloudformation-template.yaml" ]; then
    TEMPLATE_PATH="templates/cloudformation-template.yaml"
else
    echo -e "${RED}Error: No se encuentra cloudformation-template.yaml${NC}"
    echo "Buscado en:"
    echo "  - ./cloudformation-template.yaml"
    echo "  - ./templates/cloudformation-template.yaml"
    exit 1
fi

echo -e "${GREEN}✓ Plantilla encontrada: $TEMPLATE_PATH${NC}"

# Validar que la plantilla sea válida
echo -e "${YELLOW}Validando plantilla de CloudFormation...${NC}"
if aws cloudformation validate-template \
    --template-body file://$TEMPLATE_PATH \
    --region $REGION &> /dev/null; then
    echo -e "${GREEN}✓ Plantilla válida${NC}"
else
    echo -e "${RED}Error: La plantilla no es válida${NC}"
    aws cloudformation validate-template \
        --template-body file://$TEMPLATE_PATH \
        --region $REGION
    exit 1
fi

# Verificar si el stack ya existe
echo -e "${YELLOW}Verificando si el stack existe...${NC}"
if aws cloudformation describe-stacks \
    --stack-name $STACK_NAME \
    --region $REGION &> /dev/null; then
    
    echo -e "${YELLOW}El stack ya existe. Actualizando...${NC}"
    
    UPDATE_OUTPUT=$(aws cloudformation update-stack \
        --stack-name $STACK_NAME \
        --template-body file://$TEMPLATE_PATH \
        --parameters \
            ParameterKey=BedrockModelId,ParameterValue=$BEDROCK_MODEL \
            ParameterKey=AgentName,ParameterValue=CostAnalysisAgent \
            ParameterKey=LambdaTimeout,ParameterValue=30 \
        --capabilities CAPABILITY_NAMED_IAM \
        --region $REGION 2>&1)
    
    if [[ $UPDATE_OUTPUT == *"No updates are to be performed"* ]]; then
        echo -e "${YELLOW}⚠ No hay cambios para actualizar${NC}"
        exit 0
    fi
    
    echo -e "${YELLOW}Esperando a que se complete la actualización...${NC}"
    aws cloudformation wait stack-update-complete \
        --stack-name $STACK_NAME \
        --region $REGION
    
    echo -e "${GREEN}✓ Stack actualizado exitosamente${NC}"
else
    echo -e "${YELLOW}Creando nuevo stack...${NC}"
    
    aws cloudformation create-stack \
        --stack-name $STACK_NAME \
        --template-body file://$TEMPLATE_PATH \
        --parameters \
            ParameterKey=BedrockModelId,ParameterValue=$BEDROCK_MODEL \
            ParameterKey=AgentName,ParameterValue=CostAnalysisAgent \
            ParameterKey=LambdaTimeout,ParameterValue=30 \
        --capabilities CAPABILITY_NAMED_IAM \
        --region $REGION
    
    echo -e "${YELLOW}Esperando a que se complete la creación...${NC}"
    aws cloudformation wait stack-create-complete \
        --stack-name $STACK_NAME \
        --region $REGION
    
    echo -e "${GREEN}✓ Stack creado exitosamente${NC}"
fi

# Obtener outputs del stack
echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Información del Stack${NC}"
echo -e "${GREEN}========================================${NC}"

aws cloudformation describe-stacks \
    --stack-name $STACK_NAME \
    --region $REGION \
    --query 'Stacks[0].Outputs[*].[OutputKey,OutputValue]' \
    --output table

echo ""
echo -e "${GREEN}✓ Despliegue completado exitosamente${NC}"
echo ""
echo -e "${YELLOW}Próximos pasos:${NC}"
echo "1. Prepara el agente de Bedrock en la consola"
echo "2. Prueba el agente con consultas de costos"
echo "3. Revisa los logs de CloudWatch para debugging"
echo ""
