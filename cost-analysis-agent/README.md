# Lambda Cost Explorer para Bedrock Agent

Función Lambda que integra AWS Cost Explorer con Amazon Bedrock Agent para consultar costos y pronósticos.

## Características

- **Costos por servicio**: Obtiene los costos desglosados por servicio AWS con días configurables
- **Costos por rango de fechas**: Consulta costos con fechas personalizadas y granularidad (DAILY, MONTHLY, HOURLY)
- **Pronósticos**: Genera pronósticos de costos con días configurables
- **Parámetros flexibles**: Acepta parámetros desde Bedrock Agent (query params y request body)
- **Integración Bedrock**: Formato de respuesta compatible con Bedrock Agent
- **Manejo de errores**: Gestión robusta de errores con códigos HTTP apropiados
- **Logging**: Registro completo de eventos para debugging

## Archivos

- `lambda_cost_explorer.py`: Código principal de la función Lambda
- `bedrock_agent_schema.json`: Schema OpenAPI para configurar el Action Group en Bedrock
- `lambda_iam_policy.json`: Política IAM necesaria para la función
- `requirements.txt`: Dependencias de Python

## Despliegue

### 1. Crear el rol IAM

```bash
aws iam create-role \
  --role-name LambdaCostExplorerRole \
  --assume-role-policy-document '{
    "Version": "2012-10-17",
    "Statement": [{
      "Effect": "Allow",
      "Principal": {"Service": "lambda.amazonaws.com"},
      "Action": "sts:AssumeRole"
    }]
  }'

aws iam put-role-policy \
  --role-name LambdaCostExplorerRole \
  --policy-name CostExplorerAccess \
  --policy-document file://lambda_iam_policy.json
```

### 2. Crear el paquete de despliegue

```bash
pip install -r requirements.txt -t package/
cp lambda_cost_explorer.py package/
cd package && zip -r ../lambda_function.zip . && cd ..
```

### 3. Crear la función Lambda

```bash
aws lambda create-function \
  --function-name cost-explorer-bedrock \
  --runtime python3.11 \
  --role arn:aws:iam::ACCOUNT_ID:role/LambdaCostExplorerRole \
  --handler lambda_cost_explorer.lambda_handler \
  --zip-file fileb://lambda_function.zip \
  --timeout 30
```

### 4. Configurar Bedrock Agent

1. Crea un nuevo Action Group en tu Bedrock Agent
2. Sube el archivo `bedrock_agent_schema.json` como schema OpenAPI
3. Asocia la función Lambda `cost-explorer-bedrock`
4. Habilita el Action Group

## Uso con Bedrock Agent

El agente puede responder a preguntas como:

- "¿Cuáles son mis costos de AWS del último mes?"
- "Muéstrame los servicios más costosos de los últimos 60 días"
- "¿Cuál es el pronóstico de costos para los próximos 90 días?"
- "Dame los costos diarios desde el 2024-01-01 hasta el 2024-01-31"
- "Muéstrame los costos mensuales del último trimestre"

## Estructura de Respuesta

### GET /costs?days=30
```json
{
  "period": "2024-01-01 to 2024-01-31",
  "total_cost": 1234.56,
  "services": [
    {
      "service": "Amazon EC2",
      "amount": 567.89,
      "currency": "USD"
    }
  ],
  "total_services": 15
}
```

### GET /costs-by-date?start_date=2024-01-01&end_date=2024-01-31&granularity=DAILY
```json
{
  "date_range": "2024-01-01 to 2024-01-31",
  "granularity": "DAILY",
  "results": [
    {
      "period_start": "2024-01-01",
      "period_end": "2024-01-02",
      "total": 45.67,
      "top_services": [
        {"service": "Amazon EC2", "amount": 20.50}
      ]
    }
  ]
}
```

### GET /forecast?days=30
```json
{
  "forecast_period": "2024-02-01 to 2024-03-01",
  "forecasted_cost": 1300.00,
  "currency": "USD",
  "days": 30
}
```

## Permisos Requeridos

La función Lambda necesita:
- `ce:GetCostAndUsage`: Para obtener costos históricos
- `ce:GetCostForecast`: Para generar pronósticos
- CloudWatch Logs: Para logging

## Notas

- Los costos se muestran en la moneda configurada en tu cuenta AWS (generalmente USD)
- Solo se muestran los 10 servicios más costosos
- El pronóstico usa el algoritmo de AWS Cost Explorer
