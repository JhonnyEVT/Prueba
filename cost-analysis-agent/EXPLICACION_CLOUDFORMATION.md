# 📘 Explicación del CloudFormation Template

## 🎯 ¿Qué es CloudFormation?

CloudFormation es como un **"plano de construcción"** para tu infraestructura en AWS. En lugar de crear recursos manualmente (Lambda, IAM, Bedrock) uno por uno, defines todo en un archivo YAML y AWS lo crea automáticamente.

**Analogía**: Es como LEGO con instrucciones - el YAML son las instrucciones, CloudFormation es quien construye.

---

## 📋 Estructura del Archivo

```yaml
AWSTemplateFormatVersion: '2010-09-09'  # Versión del formato
Description: 'Stack completo...'         # Descripción del stack

Parameters:    # Variables configurables
Resources:     # Recursos a crear (Lambda, IAM, Bedrock)
Outputs:       # Información que se muestra al final
```

---

## 1️⃣ PARAMETERS (Parámetros)

### ¿Qué son?
Variables que puedes cambiar sin modificar el código.

```yaml
Parameters:
  BedrockModelId:
    Type: String
    Default: 'anthropic.claude-3-sonnet-20240229-v1:0'
    Description: 'ID del modelo de Bedrock a usar'
    AllowedValues:
      - 'anthropic.claude-3-sonnet-20240229-v1:0'
      - 'anthropic.claude-3-haiku-20240307-v1:0'
      - 'anthropic.claude-3-5-sonnet-20240620-v1:0'
```

**Explicación línea por línea:**
- `BedrockModelId`: Nombre del parámetro
- `Type: String`: Es un texto
- `Default`: Valor por defecto si no especificas otro
- `AllowedValues`: Solo puedes usar estos valores (validación)

**Analogía**: Como opciones en un formulario - puedes elegir entre las opciones disponibles.

### Otros parámetros:

```yaml
AgentName:
  Type: String
  Default: 'CostAnalysisAgent'
  # El nombre que tendrá tu agente

LambdaTimeout:
  Type: Number
  Default: 30
  MinValue: 10
  MaxValue: 900
  # Cuántos segundos puede ejecutarse la Lambda
```

---

## 2️⃣ RESOURCES (Recursos)

### ¿Qué son?
Los componentes reales que se crearán en AWS.

---

### 🔐 A. IAM ROLES (Roles de Seguridad)

#### LambdaExecutionRole

```yaml
LambdaExecutionRole:
  Type: AWS::IAM::Role  # Tipo de recurso
  Properties:
    RoleName: !Sub '${AWS::StackName}-LambdaRole'
    # !Sub = Sustituir variables
    # Si tu stack se llama "mi-stack", el rol será "mi-stack-LambdaRole"
```

**AssumeRolePolicyDocument** - ¿Quién puede usar este rol?

```yaml
AssumeRolePolicyDocument:
  Statement:
    - Effect: Allow
      Principal:
        Service: lambda.amazonaws.com  # Solo Lambda puede usar este rol
      Action: sts:AssumeRole
```

**Analogía**: Es como una credencial de acceso - solo Lambda puede "ponerse" este rol.

**ManagedPolicyArns** - Permisos predefinidos

```yaml
ManagedPolicyArns:
  - arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole
  # Permiso para escribir logs en CloudWatch
```

**Policies** - Permisos personalizados

```yaml
Policies:
  - PolicyName: CostExplorerAccess
    PolicyDocument:
      Statement:
        - Effect: Allow
          Action:
            - ce:GetCostAndUsage      # Puede obtener costos
            - ce:GetCostForecast      # Puede obtener pronósticos
          Resource: '*'               # En todos los recursos
```

**Analogía**: Es como dar permisos específicos - "puedes leer costos, pero no modificarlos".

---

#### BedrockAgentRole

```yaml
BedrockAgentRole:
  Type: AWS::IAM::Role
  Properties:
    AssumeRolePolicyDocument:
      Statement:
        - Effect: Allow
          Principal:
            Service: bedrock.amazonaws.com  # Solo Bedrock puede usar este rol
          Condition:
            StringEquals:
              aws:SourceAccount: !Ref AWS::AccountId  # Solo tu cuenta
            ArnLike:
              aws:SourceArn: !Sub 'arn:aws:bedrock:${AWS::Region}:${AWS::AccountId}:agent/*'
              # Solo agentes de Bedrock
```

**Seguridad Extra**: Las condiciones previenen el "confused deputy attack" - aseguran que solo TU agente de Bedrock pueda usar este rol.

**Permisos del Agente:**

```yaml
Policies:
  - PolicyName: BedrockModelAccess
    # Puede invocar el modelo de Bedrock
    Action:
      - bedrock:InvokeModel
    Resource: !Sub 'arn:aws:bedrock:${AWS::Region}::foundation-model/${BedrockModelId}'
    
  - PolicyName: LambdaInvokeAccess
    # Puede invocar la función Lambda
    Action:
      - lambda:InvokeFunction
    Resource: !GetAtt CostExplorerLambda.Arn
    # !GetAtt = Obtener atributo de otro recurso
```

---

### ⚡ B. LAMBDA FUNCTION

```yaml
CostExplorerLambda:
  Type: AWS::Lambda::Function
  Properties:
    FunctionName: !Sub '${AWS::StackName}-CostExplorer'
    Runtime: python3.11              # Versión de Python
    Handler: index.lambda_handler    # Función que se ejecuta
    Role: !GetAtt LambdaExecutionRole.Arn  # Rol IAM que usa
    Timeout: !Ref LambdaTimeout      # Usa el parámetro definido arriba
    MemorySize: 256                  # MB de RAM
```

**Environment Variables:**

```yaml
Environment:
  Variables:
    LOG_LEVEL: INFO  # Nivel de logging
```

**Code - Código Inline:**

```yaml
Code:
  ZipFile: |
    import json
    import boto3
    # ... todo el código Python aquí
```

**Nota**: El código está embebido directamente en el YAML. Para proyectos grandes, se usa S3.

**Funciones Principales del Código:**

1. **lambda_handler**: Punto de entrada
2. **extract_parameters**: Extrae parámetros del evento
3. **get_costs_by_service**: Obtiene costos por servicio
4. **get_costs_by_date_range**: Costos con fechas personalizadas
5. **get_cost_forecast**: Genera pronósticos
6. **bedrock_response**: Formatea respuesta para Bedrock

---

### 🔓 C. LAMBDA PERMISSION

```yaml
LambdaInvokePermission:
  Type: AWS::Lambda::Permission
  Properties:
    FunctionName: !Ref CostExplorerLambda
    Action: lambda:InvokeFunction
    Principal: bedrock.amazonaws.com      # Bedrock puede invocar
    SourceAccount: !Ref AWS::AccountId    # Solo tu cuenta
    SourceArn: !Sub 'arn:aws:bedrock:${AWS::Region}:${AWS::AccountId}:agent/*'
```

**¿Por qué?** Aunque el rol de Bedrock tiene permiso para invocar Lambda, Lambda también necesita permitir que Bedrock la invoque. Es una doble verificación de seguridad.

**Analogía**: Es como una puerta con dos cerraduras - ambos lados deben estar de acuerdo.

---

### 🤖 D. BEDROCK AGENT

```yaml
CostAnalysisAgent:
  Type: AWS::Bedrock::Agent
  Properties:
    AgentName: !Ref AgentName
    AgentResourceRoleArn: !GetAtt BedrockAgentRole.Arn
    FoundationModel: !Ref BedrockModelId
```

**Instruction - Prompt del Sistema:**

```yaml
Instruction: |
  Eres un asistente experto en análisis de costos de AWS...
  
  Cuando respondas:
  - Sé claro y conciso
  - Presenta datos estructurados
  - Destaca servicios costosos
```

**¿Qué hace?** Define la "personalidad" y comportamiento del agente.

**Configuración:**

```yaml
IdleSessionTTLInSeconds: 600  # Sesión expira en 10 minutos
Description: 'Agente para análisis de costos...'
```

---

### 🎬 E. ACTION GROUP

```yaml
CostAnalysisActionGroup:
  Type: AWS::Bedrock::AgentActionGroup
  Properties:
    AgentId: !Ref CostAnalysisAgent
    AgentVersion: DRAFT
    ActionGroupName: CostExplorerActions
    ActionGroupExecutor:
      Lambda: !GetAtt CostExplorerLambda.Arn  # Lambda que ejecuta las acciones
```

**ApiSchema - Definición de API (OpenAPI):**

```yaml
ApiSchema:
  Payload: |
    {
      "openapi": "3.0.0",
      "paths": {
        "/costs": {
          "get": {
            "summary": "Obtener costos por servicio",
            "parameters": [
              {
                "name": "days",
                "in": "query",
                "schema": {"type": "integer", "default": 30}
              }
            ]
          }
        }
      }
    }
```

**¿Qué hace?** Le dice al agente qué acciones puede realizar:
- `/costs` - Obtener costos
- `/costs-by-date` - Costos con fechas
- `/forecast` - Pronósticos

**Analogía**: Es como un menú de restaurante - el agente sabe qué "platos" (funciones) puede pedir.

---

### 🏷️ F. AGENT ALIAS

```yaml
AgentAlias:
  Type: AWS::Bedrock::AgentAlias
  Properties:
    AgentId: !Ref CostAnalysisAgent
    AgentAliasName: prod
    Description: 'Alias de producción...'
```

**¿Por qué?** Los alias permiten tener múltiples versiones del agente (dev, staging, prod) sin cambiar el código que lo invoca.

**Analogía**: Como tener un apodo - puedes cambiar la persona detrás del apodo sin que nadie note.

---

## 3️⃣ OUTPUTS (Salidas)

### ¿Qué son?
Información que se muestra después de crear el stack.

```yaml
Outputs:
  LambdaFunctionArn:
    Description: 'ARN de la función Lambda'
    Value: !GetAtt CostExplorerLambda.Arn
    Export:
      Name: !Sub '${AWS::StackName}-LambdaArn'
```

**Explicación:**
- `Description`: Texto descriptivo
- `Value`: El valor real (ARN de la Lambda)
- `Export`: Permite que otros stacks usen este valor

**Otros Outputs:**

```yaml
LambdaFunctionName:    # Nombre de la función
BedrockAgentId:        # ID del agente
BedrockAgentAliasId:   # ID del alias
BedrockAgentArn:       # ARN del agente
LambdaRoleArn:         # ARN del rol de Lambda
BedrockAgentRoleArn:   # ARN del rol de Bedrock
```

**¿Para qué?** Para que puedas copiar estos valores y usarlos en comandos o scripts.

---

## 🔗 Funciones Intrínsecas de CloudFormation

### !Ref
Referencia a otro recurso o parámetro

```yaml
!Ref AgentName
# Obtiene el valor del parámetro AgentName
```

### !GetAtt
Obtiene un atributo de un recurso

```yaml
!GetAtt CostExplorerLambda.Arn
# Obtiene el ARN de la Lambda
```

### !Sub
Sustituye variables en un string

```yaml
!Sub '${AWS::StackName}-LambdaRole'
# Si StackName = "mi-stack", resultado = "mi-stack-LambdaRole"
```

**Variables especiales:**
- `${AWS::StackName}` - Nombre del stack
- `${AWS::Region}` - Región (us-east-1)
- `${AWS::AccountId}` - ID de tu cuenta

---

## 🔄 Flujo de Creación

Cuando ejecutas `./deploy-improved.sh`, esto sucede:

```
1. CloudFormation lee el YAML
   ↓
2. Valida la sintaxis
   ↓
3. Crea recursos en orden de dependencias:
   
   a. LambdaExecutionRole (primero, porque Lambda lo necesita)
   b. BedrockAgentRole (primero, porque Bedrock lo necesita)
   c. CostExplorerLambda (usa LambdaExecutionRole)
   d. LambdaInvokePermission (permite que Bedrock invoque Lambda)
   e. CostAnalysisAgent (usa BedrockAgentRole)
   f. CostAnalysisActionGroup (conecta Agent con Lambda)
   g. AgentAlias (crea alias del agente)
   ↓
4. Muestra los Outputs
```

**CloudFormation es inteligente**: Detecta automáticamente las dependencias y crea los recursos en el orden correcto.

---

## 🎨 Diagrama Visual

```
┌─────────────────────────────────────────────────┐
│           CloudFormation Stack                  │
├─────────────────────────────────────────────────┤
│                                                 │
│  ┌──────────────┐         ┌─────────────────┐  │
│  │ IAM Roles    │         │ Lambda Function │  │
│  │              │────────▶│                 │  │
│  │ - Lambda     │         │ Cost Explorer   │  │
│  │ - Bedrock    │         │ API Calls       │  │
│  └──────────────┘         └─────────────────┘  │
│         │                          ▲            │
│         │                          │            │
│         ▼                          │            │
│  ┌──────────────┐                 │            │
│  │ Bedrock      │─────────────────┘            │
│  │ Agent        │                               │
│  │              │                               │
│  │ - Agent      │                               │
│  │ - ActionGroup│                               │
│  │ - Alias      │                               │
│  └──────────────┘                               │
│                                                 │
└─────────────────────────────────────────────────┘
```

---

## 💡 Conceptos Clave

### 1. Infraestructura como Código (IaC)
- Todo está definido en código (YAML)
- Versionable con Git
- Reproducible en cualquier cuenta AWS

### 2. Declarativo vs Imperativo
- **Declarativo** (CloudFormation): "Quiero una Lambda con Python 3.11"
- **Imperativo** (Scripts): "Crea una Lambda, luego configura Python 3.11, luego..."

### 3. Idempotencia
- Puedes ejecutar el mismo template múltiples veces
- CloudFormation solo hace cambios si es necesario
- Si no hay cambios, no hace nada

### 4. Rollback Automático
- Si algo falla, CloudFormation deshace todos los cambios
- Tu infraestructura queda en estado consistente

---

## 🔍 Ejemplo Práctico

### Cambiar el Timeout de Lambda

**Antes:**
```yaml
LambdaTimeout:
  Default: 30
```

**Después:**
```yaml
LambdaTimeout:
  Default: 60
```

**Ejecutar:**
```bash
./deploy-improved.sh
```

**CloudFormation:**
1. Detecta el cambio
2. Actualiza solo la Lambda
3. No toca los demás recursos

---

## 📚 Recursos para Aprender Más

### Documentación Oficial
- [CloudFormation User Guide](https://docs.aws.amazon.com/cloudformation/)
- [CloudFormation Template Reference](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/template-reference.html)

### Tutoriales
- [AWS CloudFormation Workshop](https://catalog.workshops.aws/cfn101/)
- [CloudFormation Best Practices](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/best-practices.html)

---

## ❓ Preguntas Frecuentes

### ¿Puedo modificar el YAML?
Sí, puedes cambiar cualquier valor y volver a desplegar.

### ¿Qué pasa si borro un recurso del YAML?
CloudFormation lo eliminará de AWS en el próximo despliegue.

### ¿Puedo tener múltiples stacks?
Sí, cada stack es independiente. Puedes tener dev, staging, prod.

### ¿Cómo veo qué está creando?
```bash
aws cloudformation describe-stack-events --stack-name cost-analysis-bedrock
```

### ¿Cómo elimino todo?
```bash
aws cloudformation delete-stack --stack-name cost-analysis-bedrock
```

---

## 🎓 Resumen

**CloudFormation YAML es:**
- 📋 Una plantilla que define tu infraestructura
- 🔄 Reproducible y versionable
- 🔒 Seguro con validaciones automáticas
- 🎯 Declarativo - dices QUÉ quieres, no CÓMO hacerlo
- 🛡️ Con rollback automático si algo falla

**Tu template crea:**
- 2 Roles IAM (seguridad)
- 1 Función Lambda (lógica)
- 1 Agente Bedrock (IA)
- 1 Action Group (conexión)
- 1 Alias (versión)

¡Y todo con un solo comando! 🚀
