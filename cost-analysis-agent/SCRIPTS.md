# Scripts de Despliegue

Esta carpeta contiene scripts para facilitar el despliegue y gestión del stack de análisis de costos.

## 📁 Archivos Disponibles

### Scripts Principales

| Script | Descripción | Uso |
|--------|-------------|-----|
| `deploy-improved.sh` | Script principal de despliegue mejorado | `./deploy-improved.sh` |
| `deploy.sh` | Script de despliegue básico | `./deploy.sh` |
| `test-deployment.sh` | Script para probar el despliegue | `./test-deployment.sh` |

### Archivos de Configuración

| Archivo | Descripción |
|---------|-------------|
| `config.env.example` | Ejemplo de archivo de configuración |
| `config.env` | Tu configuración personalizada (crear desde el ejemplo) |

### Documentación

| Archivo | Descripción |
|---------|-------------|
| `SETUP.md` | Guía completa de configuración |
| `DEPLOYMENT.md` | Documentación detallada de despliegue |
| `EXAMPLES.md` | Ejemplos de uso del agente |

## 🚀 Inicio Rápido

### 1. Configuración Inicial

```bash
# Copiar archivo de configuración
cp config.env.example config.env

# Editar con tus valores
nano config.env
```

### 2. Desplegar

```bash
# Opción A: Con archivo de configuración
./deploy-improved.sh

# Opción B: Con parámetros
./deploy-improved.sh -s mi-stack -r us-east-1

# Opción C: Script básico
./deploy.sh
```

### 3. Probar

```bash
./test-deployment.sh
```

## 📋 Comparación de Scripts

### deploy-improved.sh (Recomendado)

**Ventajas:**
- ✅ Validaciones completas
- ✅ Mensajes detallados con colores
- ✅ Soporte para archivo de configuración
- ✅ Detección automática de plantilla
- ✅ Verificación de Bedrock en la región
- ✅ Manejo inteligente de actualizaciones
- ✅ Outputs detallados con próximos pasos

**Usar cuando:**
- Necesitas un despliegue robusto
- Quieres validaciones completas
- Trabajas con múltiples configuraciones

### deploy.sh (Básico)

**Ventajas:**
- ✅ Simple y directo
- ✅ Menos dependencias
- ✅ Rápido para despliegues simples

**Usar cuando:**
- Necesitas un despliegue rápido
- Ya conoces la configuración
- Prefieres simplicidad

## ⚙️ Configuración

### Variables de Entorno

Puedes configurar el despliegue de tres formas:

#### 1. Archivo config.env (Recomendado)

```bash
# config.env
STACK_NAME=cost-analysis-bedrock
REGION=us-east-1
BEDROCK_MODEL=anthropic.claude-3-sonnet-20240229-v1:0
AGENT_NAME=CostAnalysisAgent
LAMBDA_TIMEOUT=30
```

#### 2. Parámetros de Línea de Comandos

```bash
./deploy-improved.sh \
  --stack-name mi-stack \
  --region us-west-2 \
  --model anthropic.claude-3-haiku-20240307-v1:0
```

#### 3. Variables de Entorno del Sistema

```bash
export STACK_NAME=mi-stack
export REGION=us-east-1
./deploy-improved.sh
```

## 🎯 Casos de Uso Comunes

### Caso 1: Primer Despliegue

```bash
# 1. Configurar
cp config.env.example config.env
nano config.env

# 2. Desplegar
./deploy-improved.sh

# 3. Probar
./test-deployment.sh
```

### Caso 2: Actualizar Stack Existente

```bash
# El script detecta automáticamente si existe
./deploy-improved.sh
```

### Caso 3: Múltiples Ambientes

```bash
# Desarrollo
./deploy-improved.sh --config dev-config.env

# Staging
./deploy-improved.sh --config staging-config.env

# Producción
./deploy-improved.sh --config prod-config.env
```

### Caso 4: Diferentes Regiones

```bash
# US East
./deploy-improved.sh -s cost-east -r us-east-1

# US West
./deploy-improved.sh -s cost-west -r us-west-2

# Europa
./deploy-improved.sh -s cost-eu -r eu-central-1
```

## 🔍 Verificación

### Verificar el Stack

```bash
aws cloudformation describe-stacks \
  --stack-name cost-analysis-bedrock \
  --query 'Stacks[0].StackStatus'
```

### Ejecutar Pruebas

```bash
# Pruebas completas
./test-deployment.sh

# Prueba específica de Lambda
aws lambda invoke \
  --function-name cost-analysis-bedrock-CostExplorer \
  --payload '{"apiPath":"/costs"}' \
  response.json
```

### Ver Logs

```bash
# Logs de CloudFormation
aws cloudformation describe-stack-events \
  --stack-name cost-analysis-bedrock

# Logs de Lambda
aws logs tail /aws/lambda/cost-analysis-bedrock-CostExplorer --follow
```

## 🐛 Troubleshooting

### Error: "Plantilla no encontrada"

```bash
# Verificar estructura de directorios
ls -la templates/cloudformation-template.yaml

# O mover la plantilla al directorio actual
cp templates/cloudformation-template.yaml .
```

### Error: "Credenciales no válidas"

```bash
# Configurar credenciales
aws configure

# Verificar
aws sts get-caller-identity
```

### Error: "Bedrock no disponible"

```bash
# Usar región compatible
./deploy-improved.sh --region us-east-1
```

### Stack en ROLLBACK_COMPLETE

```bash
# Eliminar y recrear
aws cloudformation delete-stack --stack-name cost-analysis-bedrock
aws cloudformation wait stack-delete-complete --stack-name cost-analysis-bedrock
./deploy-improved.sh
```

## 🗑️ Limpieza

### Eliminar el Stack

```bash
aws cloudformation delete-stack \
  --stack-name cost-analysis-bedrock

# Esperar a que se complete
aws cloudformation wait stack-delete-complete \
  --stack-name cost-analysis-bedrock
```

### Limpiar Archivos Temporales

```bash
rm -f response*.json
rm -f config.env
```

## 📊 Monitoreo

### CloudWatch Logs

```bash
# Ver logs en tiempo real
aws logs tail /aws/lambda/cost-analysis-bedrock-CostExplorer --follow

# Ver logs de las últimas 2 horas
aws logs tail /aws/lambda/cost-analysis-bedrock-CostExplorer --since 2h
```

### Métricas de CloudFormation

```bash
# Ver eventos del stack
aws cloudformation describe-stack-events \
  --stack-name cost-analysis-bedrock \
  --max-items 20
```

### Estado del Agente

```bash
# Obtener ID del agente
AGENT_ID=$(aws cloudformation describe-stacks \
  --stack-name cost-analysis-bedrock \
  --query 'Stacks[0].Outputs[?OutputKey==`BedrockAgentId`].OutputValue' \
  --output text)

# Ver estado
aws bedrock-agent get-agent --agent-id $AGENT_ID
```

## 💡 Tips y Mejores Prácticas

1. **Usa config.env para proyectos**: Mantén diferentes archivos para cada ambiente
2. **Versiona tu configuración**: Agrega config.env al .gitignore pero documenta los valores necesarios
3. **Prueba antes de producción**: Usa test-deployment.sh después de cada despliegue
4. **Monitorea los costos**: Bedrock y Cost Explorer tienen costos asociados
5. **Prepara el agente**: Siempre ejecuta prepare-agent después del despliegue
6. **Revisa los logs**: CloudWatch Logs es tu amigo para debugging

## 🔗 Enlaces Útiles

- [Guía de Configuración Completa](SETUP.md)
- [Documentación de Despliegue](DEPLOYMENT.md)
- [Ejemplos de Uso](EXAMPLES.md)
- [README Principal](README.md)

## 📞 Soporte

Si encuentras problemas:

1. Revisa [SETUP.md](SETUP.md) para troubleshooting
2. Ejecuta `./test-deployment.sh` para diagnóstico
3. Revisa los logs de CloudWatch
4. Verifica que todos los requisitos estén cumplidos

## 📝 Notas

- Los scripts requieren bash 4.0 o superior
- AWS CLI debe estar instalado y configurado
- Se requieren permisos de IAM apropiados
- Cost Explorer debe estar habilitado en tu cuenta
