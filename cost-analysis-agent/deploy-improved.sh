#!/bin/bash

# Script de despliegue para el stack de análisis de costos con Bedrock

set -e

# Colores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Función para mostrar ayuda
show_help() {
    echo "Uso: ./deploy.sh [OPCIONES]"
    echo ""
    echo "Opciones:"
    echo "  -s, --stack-name NAME      Nombre del stack (default: cost-analysis-bedrock)"
    echo "  -r, --region REGION        Región de AWS (default: us-east-1)"
    echo "  -m, --model MODEL          Modelo de Bedrock (default: claude-3-sonnet)"
    echo "  -c, --config FILE          Archivo de configuración (default: config.env)"
    echo "  -h, --help                 Mostrar esta ayuda"
    echo ""
    echo "Ejemplos:"
    echo "  ./deploy.sh"
    echo "  ./deploy.sh -s my-stack -r us-west-2"
    echo "  ./deploy.sh --config my-config.env"
    echo ""
}

# Cargar configuración desde archivo si existe
if [ -f "config.env" ]; then
    echo -e "${BLUE}ℹ Cargando configuración desde config.env${NC}"
    source config.env
fi

# Configuración por defecto
STACK_NAME="${STACK_NAME:-cost-analysis-bedrock}"
REGION="${REGION:-us-east-1}"
BEDROCK_MODEL="${BEDROCK_MODEL:-anthropic.claude-3-sonnet-20240229-v1:0}"
AGENT_NAME="${AGENT_NAME:-CostAnalysisAgent}"
LAMBDA_TIMEOUT="${LAMBDA_TIMEOUT:-30}"

# Procesar argumentos de línea de comandos
while [[ $# -gt 0 ]]; do
    case $1 in
        -s|--stack-name)
            STACK_NAME="$2"
            shift 2
            ;;
        -r|--region)
            REGION="$2"
            shift 2
            ;;
        -m|--model)
            BEDROCK_MODEL="$2"
            shift 2
            ;;
        -c|--config)
            if [ -f "$2" ]; then
                source "$2"
            else
                echo -e "${RED}Error: Archivo de configuración no encontrado: $2${NC}"
                exit 1
            fi
            shift 2
            ;;
        -h|--help)
            show_help
            exit 0
            ;;
        *)
            echo -e "${RED}Opción desconocida: $1${NC}"
            show_help
            exit 1
            ;;
    esac
done

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Despliegue de Stack de Análisis de Costos${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "${BLUE}Configuración:${NC}"
echo "  Stack Name:     $STACK_NAME"
echo "  Region:         $REGION"
echo "  Bedrock Model:  $BEDROCK_MODEL"
echo "  Agent Name:     $AGENT_NAME"
echo "  Lambda Timeout: $LAMBDA_TIMEOUT segundos"
echo ""

# Validar que AWS CLI esté instalado
echo -e "${YELLOW}Validando requisitos...${NC}"
if ! command -v aws &> /dev/null; then
    echo -e "${RED}✗ Error: AWS CLI no está instalado${NC}"
    echo "Instala AWS CLI: https://aws.amazon.com/cli/"
    exit 1
fi
echo -e "${GREEN}✓ AWS CLI instalado${NC}"

# Validar credenciales de AWS
if ! aws sts get-caller-identity --region $REGION &> /dev/null; then
    echo -e "${RED}✗ Error: No se pueden validar las credenciales de AWS${NC}"
    echo "Configura tus credenciales con: aws configure"
    exit 1
fi

ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
USER_ARN=$(aws sts get-caller-identity --query Arn --output text)
echo -e "${GREEN}✓ Credenciales válidas${NC}"
echo -e "${BLUE}  Cuenta: $ACCOUNT_ID${NC}"
echo -e "${BLUE}  Usuario: $USER_ARN${NC}"

# Verificar que Bedrock esté disponible en la región
echo -e "${YELLOW}Verificando disponibilidad de Bedrock en $REGION...${NC}"
if aws bedrock list-foundation-models --region $REGION &> /dev/null; then
    echo -e "${GREEN}✓ Bedrock disponible en $REGION${NC}"
else
    echo -e "${RED}✗ Error: Bedrock no está disponible en $REGION${NC}"
    echo "Regiones con Bedrock: us-east-1, us-west-2, eu-central-1, ap-southeast-1"
    exit 1
fi

# Buscar la plantilla de CloudFormation
TEMPLATE_PATH=""
if [ -f "cloudformation-template.yaml" ]; then
    TEMPLATE_PATH="cloudformation-template.yaml"
elif [ -f "templates/cloudformation-template.yaml" ]; then
    TEMPLATE_PATH="templates/cloudformation-template.yaml"
else
    echo -e "${RED}✗ Error: No se encuentra cloudformation-template.yaml${NC}"
    echo "Buscado en:"
    echo "  - ./cloudformation-template.yaml"
    echo "  - ./templates/cloudformation-template.yaml"
    exit 1
fi

echo -e "${GREEN}✓ Plantilla encontrada: $TEMPLATE_PATH${NC}"

# Validar que la plantilla sea válida
echo -e "${YELLOW}Validando plantilla de CloudFormation...${NC}"
VALIDATION_OUTPUT=$(aws cloudformation validate-template \
    --template-body file://$TEMPLATE_PATH \
    --region $REGION 2>&1)

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✓ Plantilla válida${NC}"
else
    echo -e "${RED}✗ Error: La plantilla no es válida${NC}"
    echo "$VALIDATION_OUTPUT"
    exit 1
fi

# Verificar si el stack ya existe
echo ""
echo -e "${YELLOW}Verificando si el stack existe...${NC}"
if aws cloudformation describe-stacks \
    --stack-name $STACK_NAME \
    --region $REGION &> /dev/null; then
    
    echo -e "${YELLOW}⚠ El stack ya existe. Actualizando...${NC}"
    
    UPDATE_OUTPUT=$(aws cloudformation update-stack \
        --stack-name $STACK_NAME \
        --template-body file://$TEMPLATE_PATH \
        --parameters \
            ParameterKey=BedrockModelId,ParameterValue=$BEDROCK_MODEL \
            ParameterKey=AgentName,ParameterValue=$AGENT_NAME \
            ParameterKey=LambdaTimeout,ParameterValue=$LAMBDA_TIMEOUT \
        --capabilities CAPABILITY_NAMED_IAM \
        --region $REGION 2>&1)
    
    if [[ $UPDATE_OUTPUT == *"No updates are to be performed"* ]]; then
        echo -e "${YELLOW}⚠ No hay cambios para actualizar${NC}"
        echo ""
        echo -e "${BLUE}El stack está actualizado. Mostrando información:${NC}"
        aws cloudformation describe-stacks \
            --stack-name $STACK_NAME \
            --region $REGION \
            --query 'Stacks[0].Outputs[*].[OutputKey,OutputValue]' \
            --output table
        exit 0
    fi
    
    echo -e "${YELLOW}Esperando a que se complete la actualización...${NC}"
    echo -e "${BLUE}Esto puede tomar varios minutos...${NC}"
    
    if aws cloudformation wait stack-update-complete \
        --stack-name $STACK_NAME \
        --region $REGION; then
        echo -e "${GREEN}✓ Stack actualizado exitosamente${NC}"
    else
        echo -e "${RED}✗ Error al actualizar el stack${NC}"
        echo "Revisa los eventos en CloudFormation:"
        echo "  aws cloudformation describe-stack-events --stack-name $STACK_NAME --region $REGION"
        exit 1
    fi
else
    echo -e "${YELLOW}Creando nuevo stack...${NC}"
    
    aws cloudformation create-stack \
        --stack-name $STACK_NAME \
        --template-body file://$TEMPLATE_PATH \
        --parameters \
            ParameterKey=BedrockModelId,ParameterValue=$BEDROCK_MODEL \
            ParameterKey=AgentName,ParameterValue=$AGENT_NAME \
            ParameterKey=LambdaTimeout,ParameterValue=$LAMBDA_TIMEOUT \
        --capabilities CAPABILITY_NAMED_IAM \
        --region $REGION
    
    echo -e "${YELLOW}Esperando a que se complete la creación...${NC}"
    echo -e "${BLUE}Esto puede tomar varios minutos...${NC}"
    
    if aws cloudformation wait stack-create-complete \
        --stack-name $STACK_NAME \
        --region $REGION; then
        echo -e "${GREEN}✓ Stack creado exitosamente${NC}"
    else
        echo -e "${RED}✗ Error al crear el stack${NC}"
        echo "Revisa los eventos en CloudFormation:"
        echo "  aws cloudformation describe-stack-events --stack-name $STACK_NAME --region $REGION"
        exit 1
    fi
fi

# Obtener outputs del stack
echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Información del Stack${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""

aws cloudformation describe-stacks \
    --stack-name $STACK_NAME \
    --region $REGION \
    --query 'Stacks[0].Outputs[*].[OutputKey,OutputValue]' \
    --output table

# Obtener IDs importantes
AGENT_ID=$(aws cloudformation describe-stacks \
    --stack-name $STACK_NAME \
    --region $REGION \
    --query 'Stacks[0].Outputs[?OutputKey==`BedrockAgentId`].OutputValue' \
    --output text)

LAMBDA_NAME=$(aws cloudformation describe-stacks \
    --stack-name $STACK_NAME \
    --region $REGION \
    --query 'Stacks[0].Outputs[?OutputKey==`LambdaFunctionName`].OutputValue' \
    --output text)

echo ""
echo -e "${GREEN}✓ Despliegue completado exitosamente${NC}"
echo ""
echo -e "${YELLOW}========================================${NC}"
echo -e "${YELLOW}Próximos Pasos${NC}"
echo -e "${YELLOW}========================================${NC}"
echo ""
echo -e "${BLUE}1. Preparar el agente de Bedrock:${NC}"
echo "   aws bedrock-agent prepare-agent --agent-id $AGENT_ID --region $REGION"
echo ""
echo -e "${BLUE}2. Probar la función Lambda:${NC}"
echo "   aws lambda invoke --function-name $LAMBDA_NAME \\"
echo "     --payload '{\"apiPath\":\"/costs\",\"parameters\":[{\"name\":\"days\",\"value\":\"30\"}]}' \\"
echo "     --region $REGION response.json"
echo ""
echo -e "${BLUE}3. Ver logs de CloudWatch:${NC}"
echo "   aws logs tail /aws/lambda/$LAMBDA_NAME --follow --region $REGION"
echo ""
echo -e "${BLUE}4. Abrir la consola de CloudFormation:${NC}"
echo "   https://console.aws.amazon.com/cloudformation/home?region=$REGION#/stacks"
echo ""
echo -e "${BLUE}5. Abrir la consola de Bedrock:${NC}"
echo "   https://console.aws.amazon.com/bedrock/home?region=$REGION#/agents"
echo ""
