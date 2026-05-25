# ✅ Checklist Pre-Despliegue

## Estado Actual: LISTO PARA DESPLEGAR ✅

### Requisitos Verificados

#### ✅ 1. AWS CLI
- **Estado**: Instalado
- **Versión**: aws-cli/2.34.51
- **Acción**: Ninguna

#### ✅ 2. Credenciales AWS
- **Estado**: Configuradas
- **Cuenta**: 093954665862
- **Usuario**: jhonny
- **Acción**: Ninguna

#### ✅ 3. Archivos del Proyecto
- **Estado**: Todos presentes
- ✅ cloudformation-template.yaml
- ✅ lambda_cost_explorer.py
- ✅ deploy-improved.sh (ejecutable)
- ✅ test-deployment.sh (ejecutable)
- ✅ Documentación completa
- **Acción**: Ninguna

#### ⚠️ 4. Cost Explorer
- **Estado**: Necesita habilitación
- **Acción Requerida**: Habilitar antes de usar

---

## 🚀 Pasos para Desplegar

### Paso 1: Habilitar Cost Explorer (IMPORTANTE)

```bash
# Opción A: Desde la consola web (Recomendado)
# 1. Ve a: https://console.aws.amazon.com/billing/home#/costexplorer
# 2. Clic en "Enable Cost Explorer"
# 3. Espera unos minutos a que se active

# Opción B: Verificar si ya está habilitado
aws ce get-cost-and-usage \
  --time-period Start=$(date -v-1d +%Y-%m-%d),End=$(date +%Y-%m-%d) \
  --granularity DAILY \
  --metrics UnblendedCost
```

**NOTA**: Cost Explorer puede tardar hasta 24 horas en tener datos disponibles después de habilitarlo.

### Paso 2: Desplegar el Stack

```bash
cd /Users/mac/GitRepos/Prueba/cost-analysis-agent

# Opción A: Despliegue rápido con valores por defecto
./deploy-improved.sh

# Opción B: Despliegue personalizado
cp config.env.example config.env
nano config.env  # Edita según necesites
./deploy-improved.sh
```

### Paso 3: Verificar el Despliegue

```bash
# Ejecutar pruebas automatizadas
./test-deployment.sh
```

### Paso 4: Preparar el Agente de Bedrock

```bash
# Obtener el ID del agente
AGENT_ID=$(aws cloudformation describe-stacks \
  --stack-name cost-analysis-bedrock \
  --query 'Stacks[0].Outputs[?OutputKey==`BedrockAgentId`].OutputValue' \
  --output text)

# Preparar el agente
aws bedrock-agent prepare-agent --agent-id $AGENT_ID --region us-east-1
```

---

## ⚠️ Consideraciones Importantes

### 1. Cost Explorer
- **Costo**: Primeras 100 llamadas gratis/mes, luego $0.01/llamada
- **Datos**: Puede tardar 24 horas en tener datos después de habilitarlo
- **Requisito**: DEBE estar habilitado antes de usar la Lambda

### 2. Bedrock
- **Disponibilidad**: Verifica que esté disponible en tu región
- **Regiones soportadas**: us-east-1, us-west-2, eu-central-1
- **Costo**: Variable según el modelo y uso

### 3. Lambda
- **Costo**: ~$0.20/millón de invocaciones
- **Timeout**: 30 segundos (configurable)
- **Memoria**: 256 MB

### 4. Permisos IAM
El stack creará automáticamente:
- Rol para Lambda con permisos de Cost Explorer
- Rol para Bedrock Agent con permisos de Lambda
- Políticas con principio de mínimo privilegio

---

## 🎯 Comandos Rápidos

### Desplegar
```bash
cd cost-analysis-agent
./deploy-improved.sh
```

### Verificar Estado
```bash
aws cloudformation describe-stacks \
  --stack-name cost-analysis-bedrock \
  --query 'Stacks[0].StackStatus'
```

### Ver Logs
```bash
aws logs tail /aws/lambda/cost-analysis-bedrock-CostExplorer --follow
```

### Eliminar (si es necesario)
```bash
aws cloudformation delete-stack --stack-name cost-analysis-bedrock
```

---

## 📊 Tiempo Estimado de Despliegue

- **Validaciones**: 1-2 minutos
- **Creación del Stack**: 3-5 minutos
- **Preparación del Agente**: 1-2 minutos
- **Total**: ~5-10 minutos

---

## 🆘 Si Algo Sale Mal

### Error: "Cost Explorer not enabled"
```bash
# Habilitar en: https://console.aws.amazon.com/billing/home#/costexplorer
```

### Error: "Bedrock not available"
```bash
# Cambiar región
./deploy-improved.sh --region us-east-1
```

### Error: "Stack already exists"
```bash
# El script actualizará automáticamente
./deploy-improved.sh
```

### Stack en ROLLBACK_COMPLETE
```bash
# Eliminar y recrear
aws cloudformation delete-stack --stack-name cost-analysis-bedrock
aws cloudformation wait stack-delete-complete --stack-name cost-analysis-bedrock
./deploy-improved.sh
```

---

## 📚 Documentación de Referencia

- [QUICKSTART.md](QUICKSTART.md) - Inicio rápido
- [SETUP.md](SETUP.md) - Configuración detallada
- [DEPLOYMENT.md](DEPLOYMENT.md) - Guía de despliegue
- [EXAMPLES.md](EXAMPLES.md) - Ejemplos de uso

---

## ✅ Checklist Final

Antes de ejecutar `./deploy-improved.sh`, verifica:

- [ ] AWS CLI instalado ✅
- [ ] Credenciales configuradas ✅
- [ ] Cost Explorer habilitado ⚠️ (HACER ESTO PRIMERO)
- [ ] Región soporta Bedrock (us-east-1 recomendado) ✅
- [ ] Archivos del proyecto presentes ✅
- [ ] Permisos IAM suficientes ✅

---

## 🎉 ¡Estás Listo!

Una vez que hayas habilitado Cost Explorer, ejecuta:

```bash
cd /Users/mac/GitRepos/Prueba/cost-analysis-agent
./deploy-improved.sh
```

Y sigue las instrucciones en pantalla. ¡Éxito! 🚀
