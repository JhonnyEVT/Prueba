# Ejemplos de Uso del Agente de Análisis de Costos

Este documento contiene ejemplos de cómo interactuar con el agente de Bedrock para análisis de costos.

## 🎯 Consultas Básicas

### 1. Costos del último mes
```
¿Cuáles son mis costos de AWS del último mes?
```

**Respuesta esperada:**
- Período analizado
- Costo total
- Top 10 servicios más costosos
- Número total de servicios con costo

### 2. Servicios más costosos
```
Muéstrame los 5 servicios más costosos de los últimos 30 días
```

### 3. Costos de un período específico
```
Dame los costos de los últimos 60 días
```

## 📅 Consultas con Fechas Personalizadas

### 4. Rango de fechas específico
```
Muéstrame los costos desde el 2024-01-01 hasta el 2024-01-31
```

### 5. Costos diarios
```
Dame los costos diarios del último mes
```

### 6. Costos mensuales
```
Muéstrame los costos mensuales del último trimestre con granularidad mensual
```

## 🔮 Pronósticos

### 7. Pronóstico básico
```
¿Cuál es el pronóstico de costos para el próximo mes?
```

### 8. Pronóstico extendido
```
Dame el pronóstico de costos para los próximos 90 días
```

### 9. Comparación con pronóstico
```
Compara mis costos actuales con el pronóstico del mes pasado
```

## 📊 Análisis Avanzados

### 10. Tendencias de costo
```
¿Cuál es la tendencia de mis costos en los últimos 3 meses?
```

### 11. Análisis de servicio específico
```
¿Cuánto he gastado en EC2 en los últimos 60 días?
```

### 12. Identificar incrementos
```
¿Qué servicios han aumentado su costo en el último mes?
```

## 🎨 Ejemplos de Invocación Programática

### Usando AWS CLI

```bash
# Obtener IDs del stack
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
  --session-id session-$(date +%s) \
  --input-text "¿Cuáles son mis costos del último mes?" \
  --region us-east-1 \
  output.txt

cat output.txt
```

### Usando Python (boto3)

```python
import boto3
import json

# Inicializar cliente
bedrock_agent = boto3.client('bedrock-agent-runtime', region_name='us-east-1')

# IDs del agente (obtener de CloudFormation outputs)
agent_id = 'YOUR_AGENT_ID'
agent_alias_id = 'YOUR_AGENT_ALIAS_ID'

# Invocar el agente
response = bedrock_agent.invoke_agent(
    agentId=agent_id,
    agentAliasId=agent_alias_id,
    sessionId='session-123',
    inputText='¿Cuáles son mis costos de AWS del último mes?'
)

# Procesar respuesta
for event in response['completion']:
    if 'chunk' in event:
        chunk = event['chunk']
        if 'bytes' in chunk:
            print(chunk['bytes'].decode('utf-8'))
```

### Usando Node.js (AWS SDK v3)

```javascript
const { BedrockAgentRuntimeClient, InvokeAgentCommand } = require("@aws-sdk/client-bedrock-agent-runtime");

const client = new BedrockAgentRuntimeClient({ region: "us-east-1" });

async function invokeAgent() {
  const command = new InvokeAgentCommand({
    agentId: "YOUR_AGENT_ID",
    agentAliasId: "YOUR_AGENT_ALIAS_ID",
    sessionId: `session-${Date.now()}`,
    inputText: "¿Cuáles son mis costos del último mes?"
  });

  const response = await client.send(command);
  
  for await (const event of response.completion) {
    if (event.chunk) {
      const text = new TextDecoder().decode(event.chunk.bytes);
      console.log(text);
    }
  }
}

invokeAgent();
```

## 🧪 Casos de Prueba

### Test 1: Costos básicos
**Input:** "Costos de los últimos 30 días"
**Validar:**
- Respuesta contiene período
- Respuesta contiene total
- Lista de servicios no está vacía

### Test 2: Pronóstico
**Input:** "Pronóstico para los próximos 30 días"
**Validar:**
- Respuesta contiene período futuro
- Respuesta contiene monto pronosticado
- Monto es mayor que 0

### Test 3: Rango de fechas
**Input:** "Costos desde 2024-01-01 hasta 2024-01-31"
**Validar:**
- Respuesta contiene fechas especificadas
- Datos están en el rango correcto

### Test 4: Granularidad
**Input:** "Costos diarios del último mes"
**Validar:**
- Respuesta contiene múltiples períodos
- Granularidad es DAILY

## 💡 Tips de Uso

### Mejores Prácticas

1. **Sé específico con las fechas**
   - ✅ "Costos desde 2024-01-01 hasta 2024-01-31"
   - ❌ "Costos del mes pasado" (puede ser ambiguo)

2. **Especifica la granularidad cuando sea importante**
   - ✅ "Costos diarios del último mes"
   - ✅ "Costos mensuales del último año"

3. **Usa rangos de fechas razonables**
   - ✅ 30-90 días para análisis detallado
   - ✅ 6-12 meses para tendencias

4. **Combina consultas con análisis**
   - "Muéstrame los costos del último mes y compáralos con el mes anterior"
   - "Dame el pronóstico y explica qué servicios están impactando más"

### Limitaciones

- **Cost Explorer API**: Máximo 100 llamadas gratuitas/mes
- **Granularidad HOURLY**: Solo disponible para los últimos 14 días
- **Pronósticos**: Mínimo 30 días hacia adelante
- **Datos históricos**: Disponibles desde que Cost Explorer fue habilitado

## 🔍 Debugging

### Ver logs de Lambda
```bash
aws logs tail /aws/lambda/cost-analysis-bedrock-CostExplorer --follow
```

### Probar Lambda directamente
```bash
aws lambda invoke \
  --function-name cost-analysis-bedrock-CostExplorer \
  --payload '{
    "apiPath": "/costs",
    "parameters": [{"name": "days", "value": "30"}]
  }' \
  response.json

cat response.json | jq '.'
```

### Ver eventos del agente
```bash
# Habilitar logging del agente en CloudWatch
aws bedrock-agent update-agent \
  --agent-id YOUR_AGENT_ID \
  --agent-name CostAnalysisAgent \
  --enable-user-input-logging \
  --enable-agent-logging
```

## 📈 Métricas y Monitoreo

### CloudWatch Metrics para Lambda
- Invocations
- Duration
- Errors
- Throttles

### CloudWatch Metrics para Bedrock
- InvocationCount
- InvocationLatency
- ClientErrors
- ServerErrors

### Alarmas Recomendadas
```bash
# Alarma para errores de Lambda
aws cloudwatch put-metric-alarm \
  --alarm-name cost-explorer-lambda-errors \
  --alarm-description "Alerta cuando hay errores en Lambda" \
  --metric-name Errors \
  --namespace AWS/Lambda \
  --statistic Sum \
  --period 300 \
  --evaluation-periods 1 \
  --threshold 5 \
  --comparison-operator GreaterThanThreshold \
  --dimensions Name=FunctionName,Value=cost-analysis-bedrock-CostExplorer
```

## 🎓 Recursos Adicionales

- [Documentación de Bedrock Agents](https://docs.aws.amazon.com/bedrock/latest/userguide/agents.html)
- [API de Cost Explorer](https://docs.aws.amazon.com/cost-management/latest/APIReference/)
- [Mejores prácticas de Cost Explorer](https://docs.aws.amazon.com/cost-management/latest/userguide/ce-best-practices.html)
