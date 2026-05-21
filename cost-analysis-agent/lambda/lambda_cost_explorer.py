import json
import boto3
from datetime import datetime, timedelta

ce_client = boto3.client('ce')

def lambda_handler(event, context):
    print(f"Received event: {json.dumps(event)}")
    
    try:
        api_path = event.get('apiPath', '')
        parameters = extract_parameters(event)
        
        if api_path == '/costs':
            result = get_costs_by_service(parameters)
        elif api_path == '/costs-by-date':
            result = get_costs_by_date_range(parameters)
        elif api_path == '/forecast':
            result = get_cost_forecast(parameters)
        else:
            return bedrock_response(event, 400, {'error': 'Invalid API path'})
        
        return bedrock_response(event, 200, result)
    
    except Exception as e:
        print(f"Error: {str(e)}")
        return bedrock_response(event, 500, {'error': str(e)})

def extract_parameters(event):
    params = {}
    
    if 'parameters' in event:
        for param in event['parameters']:
            params[param['name']] = param['value']
    
    if 'requestBody' in event and 'content' in event['requestBody']:
        content = event['requestBody']['content']
        if 'application/json' in content:
            body = json.loads(content['application/json']['body'])
            params.update(body)
    
    return params

def parse_date(date_str, default_offset_days=0):
    if not date_str:
        return (datetime.now().date() + timedelta(days=default_offset_days)).strftime('%Y-%m-%d')
    
    try:
        parsed = datetime.strptime(date_str, '%Y-%m-%d')
        return parsed.strftime('%Y-%m-%d')
    except:
        return (datetime.now().date() + timedelta(days=default_offset_days)).strftime('%Y-%m-%d')

def get_costs_by_service(params):
    days = int(params.get('days', 30))
    end_date = datetime.now().date()
    start_date = end_date - timedelta(days=days)
    
    response = ce_client.get_cost_and_usage(
        TimePeriod={
            'Start': start_date.strftime('%Y-%m-%d'),
            'End': end_date.strftime('%Y-%m-%d')
        },
        Granularity='MONTHLY',
        Metrics=['UnblendedCost'],
        GroupBy=[{'Type': 'DIMENSION', 'Key': 'SERVICE'}]
    )
    
    costs = []
    for result in response['ResultsByTime']:
        for group in result['Groups']:
            service = group['Keys'][0]
            amount = float(group['Metrics']['UnblendedCost']['Amount'])
            if amount > 0:
                costs.append({
                    'service': service,
                    'amount': round(amount, 2),
                    'currency': group['Metrics']['UnblendedCost']['Unit']
                })
    
    costs.sort(key=lambda x: x['amount'], reverse=True)
    total = sum(c['amount'] for c in costs)
    
    return {
        'period': f'{start_date} to {end_date}',
        'total_cost': round(total, 2),
        'services': costs[:10],
        'total_services': len(costs)
    }

def get_costs_by_date_range(params):
    start_date = parse_date(params.get('start_date'), -30)
    end_date = parse_date(params.get('end_date'), 0)
    granularity = params.get('granularity', 'DAILY').upper()
    
    if granularity not in ['DAILY', 'MONTHLY', 'HOURLY']:
        granularity = 'DAILY'
    
    response = ce_client.get_cost_and_usage(
        TimePeriod={
            'Start': start_date,
            'End': end_date
        },
        Granularity=granularity,
        Metrics=['UnblendedCost'],
        GroupBy=[{'Type': 'DIMENSION', 'Key': 'SERVICE'}]
    )
    
    results = []
    for time_period in response['ResultsByTime']:
        period_start = time_period['TimePeriod']['Start']
        period_end = time_period['TimePeriod']['End']
        
        services = []
        total = 0
        
        for group in time_period['Groups']:
            service = group['Keys'][0]
            amount = float(group['Metrics']['UnblendedCost']['Amount'])
            if amount > 0:
                services.append({
                    'service': service,
                    'amount': round(amount, 2)
                })
                total += amount
        
        services.sort(key=lambda x: x['amount'], reverse=True)
        
        results.append({
            'period_start': period_start,
            'period_end': period_end,
            'total': round(total, 2),
            'top_services': services[:5]
        })
    
    return {
        'date_range': f'{start_date} to {end_date}',
        'granularity': granularity,
        'results': results
    }

def get_cost_forecast(params):
    days = int(params.get('days', 30))
    start_date = datetime.now().date()
    end_date = start_date + timedelta(days=days)
    
    response = ce_client.get_cost_forecast(
        TimePeriod={
            'Start': start_date.strftime('%Y-%m-%d'),
            'End': end_date.strftime('%Y-%m-%d')
        },
        Metric='UNBLENDED_COST',
        Granularity='MONTHLY'
    )
    
    forecast_amount = float(response['Total']['Amount'])
    
    return {
        'forecast_period': f'{start_date} to {end_date}',
        'forecasted_cost': round(forecast_amount, 2),
        'currency': response['Total']['Unit'],
        'days': days
    }

def bedrock_response(event, status_code, body):
    return {
        'messageVersion': '1.0',
        'response': {
            'actionGroup': event.get('actionGroup', ''),
            'apiPath': event.get('apiPath', ''),
            'httpMethod': event.get('httpMethod', 'GET'),
            'httpStatusCode': status_code,
            'responseBody': {
                'application/json': {
                    'body': json.dumps(body)
                }
            }
        }
    }
