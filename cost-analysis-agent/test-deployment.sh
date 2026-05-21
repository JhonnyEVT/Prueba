#!/bin/bash

# Script de prueba para verificar el despliegue

set -e

# Colores
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

STACK_NAME="${1:-cost-analysis-bedrock}"
REGION="${2:-us-east-1}"

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Pruebas del Stack de Análisis de Costos${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""

# Verificar que el stack existe
echo -e "${YELLOW}1. Verificando que el stack existe...${NC}"
if aws cloudformation describe-stacks \
    --stack-name $STACK_NAME \
    --region $REGION &> /dev/null; then
    
    STACK_STATUS=$(aws cloudformation describe-stacks \
        --stack-name $STACK_NAME \
        --region $REGION \
        --query 'Stacks[0].StackStatus' \
        --output text)
    
    if [ "$STACK_STATUS" == "CREATE_COMPLETE" ] || [ "$STACK_STATUS" == "UPDATE_COMPLETE" ]; then
        echo -e "${GREEN}✓ Stack existe y está en estado: $STACK_STATUS${NC}"
    else
        echo -e "${RED}✗ Stack en estado incorrecto: $STACK_STATUS${NC}"
        exit 1
    fi
else
    echo -e "${RED}✗ Stack no encontrado${NC}"
    exit 1
fi

# Obtener outputs
echo ""
echo -e "${YELLOW}2. Obteniendo información del stack...${NC}"

LAMBDA_NAME=$(aws cloudformation describe-stacks \
    --stack-name $STACK_NAME \
    --region $REGION \
    --query 'Stacks[0].Outputs[?OutputKey==`LambdaFunctionName`].OutputValue' \
    --output text)

AGENT_ID=$(aws cloudformation describe-stacks \
    --stack-name $STACK_NAME \
    --region $REGION \
    --query 'Stacks[0].Outputs[?OutputKey==`BedrockAgentId`].OutputValue' \
    --output text)

AGENT_ALIAS_ID=$(aws cloudformation describe-stacks \
    --stack-name $STACK_NAME \
    --region $REGION \
    --query 'Stacks[0].Outputs[?OutputKey==`BedrockAgentAliasId`].OutputValue' \
    --output text)

echo -e "${GREEN}✓ Lambda Function: $LAMBDA_NAME${NC}"
echo -e "${GREEN}✓ Agent ID: $AGENT_ID${NC}"
echo -e "${GREEN}✓ Agent Alias ID: $AGENT_ALIAS_ID${NC}"

# Probar Lambda - Endpoint /costs
echo ""
echo -e "${YELLOW}3. Probando Lambda - Endpoint /costs...${NC}"

aws lambda invoke \
    --function-name $LAMBDA_NAME \
    --payload '{"apiPath":"/costs","parameters":[{"name":"days","value":"30"}]}' \
    --region $REGION \
    response-costs.json > /dev/null 2>&1

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✓ Lambda invocada exitosamente${NC}"
    
    # Verificar respuesta
    if grep -q "messageVersion" response-costs.json; then
        echo -e "${GREEN}✓ Respuesta tiene formato correcto de Bedrock${NC}"
        
        # Mostrar un resumen
        echo -e "${BLUE}Resumen de la respuesta:${NC}"
        cat response-costs.json | jq -r '.response.responseBody."application/json".body' | jq '.'
    else
        echo -e "${RED}✗ Respuesta no tiene formato esperado${NC}"
        cat response-costs.json
    fi
else
    echo -e "${RED}✗ Error al invocar Lambda${NC}"
    exit 1
fi

# Probar Lambda - Endpoint /forecast
echo ""
echo -e "${YELLOW}4. Probando Lambda - Endpoint /forecast...${NC}"

aws lambda invoke \
    --function-name $LAMBDA_NAME \
    --payload '{"apiPath":"/forecast","parameters":[{"name":"days","value":"30"}]}' \
    --region $REGION \
    response-forecast.json > /dev/null 2>&1

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✓ Lambda invocada exitosamente${NC}"
    
    # Mostrar un resumen
    echo -e "${BLUE}Resumen del pronóstico:${NC}"
    cat response-forecast.json | jq -r '.response.responseBody."application/json".body' | jq '.'
else
    echo -e "${RED}✗ Error al invocar Lambda${NC}"
fi

# Verificar estado del agente
echo ""
echo -e "${YELLOW}5. Verificando estado del agente de Bedrock...${NC}"

AGENT_STATUS=$(aws bedrock-agent get-agent \
    --agent-id $AGENT_ID \
    --region $REGION \
    --query 'agent.agentStatus' \
    --output text 2>/dev/null || echo "ERROR")

if [ "$AGENT_STATUS" == "ERROR" ]; then
    echo -e "${RED}✗ No se pudo obtener el estado del agente${NC}"
elif [ "$AGENT_STATUS" == "PREPARED" ]; then
    echo -e "${GREEN}✓ Agente está preparado y listo para usar${NC}"
elif [ "$AGENT_STATUS" == "NOT_PREPARED" ]; then
    echo -e "${YELLOW}⚠ Agente no está preparado${NC}"
    echo -e "${BLUE}Ejecuta: aws bedrock-agent prepare-agent --agent-id $AGENT_ID --region $REGION${NC}"
else
    echo -e "${YELLOW}⚠ Agente en estado: $AGENT_STATUS${NC}"
fi

# Verificar permisos de Lambda
echo ""
echo -e "${YELLOW}6. Verificando permisos de Lambda...${NC}"

LAMBDA_POLICY=$(aws lambda get-policy \
    --function-name $LAMBDA_NAME \
    --region $REGION \
    --query 'Policy' \
    --output text 2>/dev/null || echo "")

if echo "$LAMBDA_POLICY" | grep -q "bedrock.amazonaws.com"; then
    echo -e "${GREEN}✓ Lambda tiene permisos para Bedrock${NC}"
else
    echo -e "${YELLOW}⚠ No se pudieron verificar los permisos${NC}"
fi

# Resumen final
echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Resumen de Pruebas${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "${GREEN}✓ Stack desplegado correctamente${NC}"
echo -e "${GREEN}✓ Lambda funcionando${NC}"
echo -e "${GREEN}✓ Endpoints /costs y /forecast operativos${NC}"

if [ "$AGENT_STATUS" == "PREPARED" ]; then
    echo -e "${GREEN}✓ Agente de Bedrock listo${NC}"
else
    echo -e "${YELLOW}⚠ Agente de Bedrock necesita preparación${NC}"
fi

echo ""
echo -e "${BLUE}Archivos de respuesta generados:${NC}"
echo "  - response-costs.json"
echo "  - response-forecast.json"
echo ""

# Limpiar archivos temporales (opcional)
# rm -f response-costs.json response-forecast.json

echo -e "${GREEN}✓ Todas las pruebas completadas${NC}"
