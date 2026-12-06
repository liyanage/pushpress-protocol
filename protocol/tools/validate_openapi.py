"""Validate OpenAPI structure, local references, catalog coverage and captured wire projections offline."""
import json
import re
from pathlib import Path
from urllib.parse import unquote, urlsplit

import yaml
from jsonschema import Draft202012Validator
from openapi_spec_validator import validate

from generate_openapi import ROOT, render
from validate_assets import check_credentials, main as validate_assets


def require(condition, message):
    if not condition:
        raise ValueError(message)


def read(path):
    return yaml.safe_load(path.read_text()) if path.suffix == '.yaml' else json.loads(path.read_text())


def resolve(reference, current):
    parts = urlsplit(reference)
    require(not parts.scheme and not parts.netloc and not parts.query, 'Only local $refs are allowed')
    path = (current.parent / unquote(parts.path)).resolve() if parts.path else current
    require(path.is_relative_to(ROOT.parent), 'Reference escapes checkout')
    obj = read(path)
    if parts.fragment:
        require(parts.fragment.startswith('/'), 'Only JSON Pointer fragments are supported')
        for part in unquote(parts.fragment)[1:].split('/'):
            key = part.replace('~1', '/').replace('~0', '~')
            obj = obj[int(key)] if isinstance(obj, list) else obj[key]
    return obj, path


def expand(value, current):
    if isinstance(value, dict):
        if '$ref' in value:
            target, path = resolve(value['$ref'], current)
            return {**expand(target, path), **{k: expand(v, current) for k, v in value.items() if k != '$ref'}}
        return {k: expand(v, current) for k, v in value.items()}
    if isinstance(value, list):
        return [expand(v, current) for v in value]
    return value


def main():
    path = ROOT / 'openapi.yaml'
    require(path.read_text() == render(), 'Generated OpenAPI has drifted; regenerate it')
    spec = read(path)
    check_credentials(spec)
    # Expand all $refs ourselves (including refs inside evidence extensions) with local-only resolution.
    expanded = expand(spec, path)
    validate(expanded)
    # Also validate the published multi-file document with its actual external-reference base URI.
    validate(spec, base_uri=path.as_uri())
    validate_assets()
    catalog = read(ROOT / 'catalog.json')['operations']
    known = spec['paths']['/v2/graph/graphql']['post']['x-graphql-operations']
    by_name = {o['name']: o for o in known}
    require(len(by_name) == len(known), 'Duplicate GraphQL operation metadata')
    operation_ids = []
    for item in spec['paths'].values():
        for operation in item.values():
            operation_ids.append(operation['operationId'])
            require(operation['x-evidence']['coverage'] == 'partial', 'Missing partial-coverage label')
    require(len(set(operation_ids)) == len(operation_ids), 'Duplicate operationId')
    projected = 0
    for source in catalog:
        method = source['method'].lower()
        operation = spec['paths'][source['path']][method]
        resolved = expanded['paths'][source['path']][method]
        if source['operation']:
            require(by_name[source['operation']]['evidence']['catalogId'] == source['id'], 'GraphQL source mapping changed')
            for document in by_name[source['operation']]['documents']:
                require((ROOT / document).is_file(), 'Missing GraphQL document')
        else:
            require(operation['operationId'] == source['id'], 'REST source mapping changed')
            require(operation['x-observed-auth-roles'] == source['authRoles'], 'Auth evidence drift')
            expected_server = ('https://{gymSubdomain}.pushpress.com' if source['id'].startswith('web-')
                               else 'https://' + source['host'])
            require(operation.get('servers', spec['servers'])[0]['url'] == expected_server, 'Incorrect service origin')
            require(set(map(str, source['statuses'])) <= set(operation['responses']), 'Missing observed status')
        parameters = {(p['in'], p['name']): p for p in resolved.get('parameters', [])}
        require({name for location, name in parameters if location == 'path'} ==
                set(re.findall(r'\{([^}]+)\}', source['path'])), 'Path parameter mismatch')
        require({name for location, name in parameters if location == 'query'} == set(source['queryParameters']),
                'Query parameter coverage mismatch')
        for sample in read(ROOT / source['examples'])['samples']:
            request = sample['request']
            for name, value in request['pathParameters'].items():
                param = parameters[('path', name)]
                require(param['required'] is True, 'Path parameter not required')
                Draft202012Validator(param['schema']).validate(value)
            for name, values in request['query'].items():
                param = parameters[('query', name)]
                require(param['x-requiredness'] == 'unknown' and param['required'] is False,
                        'Query requiredness inferred from sample presence')
                if param['schema'].get('type') == 'array':
                    require(param['style'] == 'form' and param['explode'] is True, 'Repeated-key encoding changed')
                    value = values
                else:
                    require(len(values) == 1, 'Lost repeated query value')
                    value = values[0]
                Draft202012Validator(param['schema']).validate(value)
            if 'requestBody' in resolved:
                schema = resolved['requestBody']['content']['application/json']['schema']
                Draft202012Validator(schema).validate(request['body'])
                require(not ('pathParameters' in schema.get('properties', {}) or 'body' in schema.get('properties', {})),
                        'Capture request envelope incorrectly used as wire body')
            else:
                require(request['body'] in [None, {}], 'Nonempty request body omitted')
            response = resolved['responses'][str(sample['response']['status'])]
            if source['path'].startswith('/landing/plans'):
                require('application/json' not in response.get('content', {}), 'HTML/redirect normalized as JSON on the wire')
                require('x-normalized-capture-schema' in response, 'Missing normalized capture reference')
            else:
                Draft202012Validator(response['content']['application/json']['schema']).validate(sample['response']['body'])
            projected += 1
    expected_paths = {o['path'] for o in catalog}
    require(set(spec['paths']) == expected_paths, 'Undocumented or invented HTTP path')
    require(set(by_name) == {o['operation'] for o in catalog if o['operation']} | {'CancelReservation'},
            'GraphQL coverage mismatch')
    cancellation = by_name['CancelReservation']
    require((ROOT / cancellation['documents'][0]).is_file(), 'Missing cancellation mutation document')
    require(cancellation['evidence']['level'] == 'vendor-source-and-live-verified', 'Cancellation mislabeled as captured')
    require((ROOT / cancellation['evidence']['report']).is_file(), 'Missing cancellation evidence report')
    print(f'OpenAPI 3.1 validation passed: {len(operation_ids)} HTTP operations, {len(known)} linked GraphQL operations, '
          f'{projected} captured request/response projections, all local references and generation check.')


if __name__ == '__main__':
    main()
