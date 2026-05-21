.PHONY: help validate deploy update delete status outputs logs test clean

# Variables
STACK_NAME ?= cost-analysis-bedrock
REGION ?= us-east-1
TEMPLATE = cloudformation-template.yaml
PARAMETERS = parameters.json

help:
	@echo "Comandos disponibles:"
	@echo "  make validate    - Validar la plantilla de CloudFormation"
	@echo "  make deploy      - Desplegar el stack completo"
	@echo "  make update      - Actualizar el stack existente"
	@echo "  make delete      - Eliminar el stack"
	@echo "  make status      - Ver el estado del stack"
	@echo "  make outputs     - Ver los outputs del stack"
	@echo "  make logs        - Ver logs de Lambda en tiempo real"
	@echo "  make test        - Probar la función Lambda"
	@echo "  make prepare     - Preparar el agente de Bedrock"
	@echo "  make clean       - Limpiar archivos temporales"

validate:
	@echo "Validando plantilla..."
	@aws cloudformation validate-template \
		--template-body file://$(TEMPLATE) \
		--region $(REGION)
	@echo "✓ Plantilla válida"

deploy:
	@echo "Desplegando stack $(STACK_NAME)..."
	@aws cloudformation create-stack \
		--stack-name $(STACK_NAME) \
		--template-body file://$(TEMPLATE) \
		--parameters file://$(PARAMETERS) \
		--capabilities CAPABILITY_NAMED_IAM \
		--region $(REGION)
	@echo "Esperando a que se complete el despliegue..."
	@aws cloudformation wait stack-create-complete \
		--stack-name $(STACK_NAME) \
		--region $(REGION)
	@echo "✓ Stack desplegado exitosamente"
	@$(MAKE) outputs

update:
	@echo "Actualizando stack $(STACK_NAME)..."
	@aws cloudformation update-stack \
		--stack-name $(STACK_NAME) \
		--template-body file://$(TEMPLATE) \
		--parameters file://$(PARAMETERS) \
		--capabilities CAPABILITY_NAMED_IAM \
		--region $(REGION) || true
	@echo "Esperando a que se complete la actualización..."
	@aws cloudformation wait stack-update-complete \
		--stack-name $(STACK_NAME) \
		--region $(REGION) || true
	@echo "✓ Stack actualizado"
	@$(MAKE) outputs

delete:
	@echo "Eliminando stack $(STACK_NAME)..."
	@aws cloudformation delete-stack \
		--stack-name $(STACK_NAME) \
		--region $(REGION)
	@echo "Esperando a que se complete la eliminación..."
	@aws cloudformation wait stack-delete-complete \
		--stack-name $(STACK_NAME) \
		--region $(REGION)
	@echo "✓ Stack eliminado"

status:
	@aws cloudformation describe-stacks \
		--stack-name $(STACK_NAME) \
		--region $(REGION) \
		--query 'Stacks[0].[StackName,StackStatus,CreationTime]' \
		--output table

outputs:
	@echo "Outputs del stack:"
	@aws cloudformation describe-stacks \
		--stack-name $(STACK_NAME) \
		--region $(REGION) \
		--query 'Stacks[0].Outputs[*].[OutputKey,OutputValue]' \
		--output table

logs:
	@echo "Mostrando logs de Lambda (Ctrl+C para salir)..."
	@FUNCTION_NAME=$$(aws cloudformation describe-stacks \
		--stack-name $(STACK_NAME) \
		--region $(REGION) \
		--query 'Stacks[0].Outputs[?OutputKey==`LambdaFunctionName`].OutputValue' \
		--output text); \
	aws logs tail /aws/lambda/$$FUNCTION_NAME --follow --region $(REGION)

test:
	@echo "Probando función Lambda..."
	@FUNCTION_NAME=$$(aws cloudformation describe-stacks \
		--stack-name $(STACK_NAME) \
		--region $(REGION) \
		--query 'Stacks[0].Outputs[?OutputKey==`LambdaFunctionName`].OutputValue' \
		--output text); \
	aws lambda invoke \
		--function-name $$FUNCTION_NAME \
		--payload '{"apiPath":"/costs","parameters":[{"name":"days","value":"30"}]}' \
		--region $(REGION) \
		response.json; \
	cat response.json | jq '.' && rm response.json

prepare:
	@echo "Preparando agente de Bedrock..."
	@AGENT_ID=$$(aws cloudformation describe-stacks \
		--stack-name $(STACK_NAME) \
		--region $(REGION) \
		--query 'Stacks[0].Outputs[?OutputKey==`BedrockAgentId`].OutputValue' \
		--output text); \
	aws bedrock-agent prepare-agent \
		--agent-id $$AGENT_ID \
		--region $(REGION)
	@echo "✓ Agente preparado"

clean:
	@echo "Limpiando archivos temporales..."
	@rm -f response.json
	@rm -f lambda_function.zip
	@echo "✓ Limpieza completada"
