"""Generate the partial OpenAPI view from the captured catalog; never calls an API."""
import argparse
import json
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parents[1]
DOCS = 'https://github.com/liyanage/pushpress-protocol/blob/main/protocol/'


def load(path):
    return json.loads((ROOT / path).read_text())


def ref(path):
    return {'$ref': './' + path}


def pointer(name):
    return name.replace('~', '~0').replace('/', '~1')


def evidence(operation):
    return {
        'level': 'captured', 'coverage': 'partial', 'captureDate': '2026-11-21',
        'catalogId': operation['id'], 'sampleCount': operation['count'],
        'examples': './' + operation['examples'],
        'requestEnvelopeSchema': ref(operation['requestSchema']),
        'responseSnapshotSchema': ref(operation['responseSchema']),
        'limitations': ['Field presence does not establish requiredness or complete nullability.',
                        'Unseen values, fields, status codes and errors may be valid.'],
    }


def generate():
    catalog = load('catalog.json')['operations']
    spec = {
        'openapi': '3.1.1',
        'info': {
            'title': 'PushPress observed member API (unofficial, partial)', 'version': '0.1.0',
            'description': (
                'Reverse-engineered documentation, not a vendor contract. Covers the November 21, 2026 '
                'capture and separately evidenced cancellation supplement. Schemas are snapshots: '
                'null-only types and empty arrays express observations, not universal restrictions. '
                'Requiredness, auth necessity and full error sets remain unknown unless explicitly stated. '
                'Core class Z-suffixed timestamps can represent gym-local wall time; do not automatically '
                'convert them as UTC. No live requests are needed to generate or validate this document. '
                'Read OPENAPI.md and PROTOCOL.md before generating a client or executing requests.'),
        },
        'jsonSchemaDialect': 'https://json-schema.org/draft/2020-12/schema',
        'servers': [{'url': 'https://api.pushpress.com', 'description': 'Observed Core API origin'}],
        'security': [{'bearerAuth': []}],
        'externalDocs': {'description': 'Evidence, conventions and limitations', 'url': DOCS + 'OPENAPI.md'},
        'x-evidence': {'coverage': 'partial', 'official': False, 'catalog': './catalog.json',
                       'requirednessPolicy': 'Unknown except path parameters and explicitly sourced GraphQL syntax.',
                       'timestampPolicy': 'Core raw class Z timestamps are gym wall time; see PROTOCOL.md section 7.4.'},
        'tags': [{'name': n} for n in ['Core REST', 'Train', 'Gym website', 'GraphQL']],
        'paths': {},
        'components': {'securitySchemes': {'bearerAuth': {
            'type': 'http', 'scheme': 'bearer', 'bearerFormat': 'JWT',
            'description': 'Observed bearer transport. Public and member tokens are distinct contexts, not OAuth scopes. '
                           'Use only an authorized session; role requirements and token necessity were not exhaustively tested.',
        }}, 'schemas': {}},
    }
    # Keep all 70 original snapshot schemas reusable without copying or weakening them.
    for o in catalog:
        for kind in ['request', 'response']:
            spec['components']['schemas'][o['id'] + '-' + kind] = ref(o[kind + 'Schema'])
    for o in catalog:
        if o['operation']:
            continue
        samples = load(o['examples'])['samples']
        request = load(o['requestSchema'])['properties']
        is_web = o['id'].startswith('web-')
        is_html = o['path'].startswith('/landing/plans')
        tag = 'Gym website' if is_web else ('Train' if o['host'] == 'trainapi.pushpress.com' else 'Core REST')
        op = {
            'operationId': o['id'], 'summary': o['method'] + ' ' + o['path'], 'tags': [tag],
            'description': 'Observed endpoint; incomplete contract. Query/body requiredness and unseen errors are unknown. '
                           'Referenced schemas preserve observed shapes only; see x-evidence and the protocol guide.',
            'x-evidence': evidence(o), 'x-observed-auth-roles': o['authRoles'],
            'responses': {},
        }
        if is_web:
            op['servers'] = [{'url': 'https://{gymSubdomain}.pushpress.com',
                              'description': 'Template inferred from the captured gym host; other gyms were not tested.',
                              'variables': {'gymSubdomain': {'default': 'example-gym',
                                  'description': 'Synthetic placeholder; replace only with your authorized gym subdomain.'}}}]
        elif o['host'] != 'api.pushpress.com':
            op['servers'] = [{'url': 'https://' + o['host'], 'description': 'Observed Train API origin'}]
        if o['authRoles'] == ['none']:
            op['security'] = []
            op['description'] += ' No Authorization header was observed; this does not prove the absence of other auth context.'
        parameters = []
        for name in request['pathParameters'].get('properties', {}):
            param = {'name': name, 'in': 'path', 'required': True,
                     'description': 'Required to instantiate the captured path template.',
                     'schema': ref(o['requestSchema'] + '#/properties/pathParameters/properties/' + pointer(name))}
            if name == 'token':
                param['description'] = 'Sensitive verification token carried in the URL path. Never log or publish real values.'
                param['x-sensitive'] = True
            parameters.append(param)
        for name in o['queryParameters']:
            repeated = any(len(s['request']['query'].get(name, [])) > 1 for s in samples)
            fragment = '#/properties/query/properties/' + pointer(name)
            parameters.append({
                'name': name, 'in': 'query', 'required': False, 'style': 'form', 'explode': True,
                'description': ('Repeated key observed; values retain their order. ' if repeated else
                                'Single wire value observed; repetition support is unknown. ') +
                               'Omission support is unknown; required=false avoids claiming an unverified requirement.',
                'schema': ref(o['requestSchema'] + fragment + ('' if repeated else '/items')),
                'x-requiredness': 'unknown', 'x-repetition': 'observed' if repeated else 'unknown',
                **({'x-sensitive': True} if name == 'JWT' else {}),
            })
        if parameters:
            op['parameters'] = parameters
        bodies = [s['request']['body'] for s in samples if s['request']['body'] is not None]
        if bodies and o['method'] not in ['GET', 'HEAD']:
            op['requestBody'] = {'required': False, 'description': 'Observed JSON body. Requiredness is unknown.',
                                 'x-requiredness': 'unknown', 'content': {'application/json': {
                                     'schema': ref(o['requestSchema'] + '#/properties/body')}}}
        elif bodies:
            if any(body != {} for body in bodies):
                raise ValueError('Nonempty GET/HEAD body needs manual review: ' + o['id'])
            op['x-evidence']['getBodyNote'] = (
                'The normalized capture contains an empty object body. No GET requestBody is prescribed: '
                'its wire significance and necessity are unverified. Consult the request snapshot.')
        for status in o['statuses']:
            response = {'description': f'Observed HTTP {status}; the response schema is not exhaustive.'}
            if is_html and status == 200:
                response['description'] += ' HTML document, not the normalized nextData fixture object.'
                response['content'] = {'text/html': {'schema': {'type': 'string',
                    'description': 'HTML containing Next.js bootstrap data; extraction is documented in PROTOCOL.md.'}}}
                response['x-normalized-capture-schema'] = ref(o['responseSchema'])
            elif is_html and status == 307:
                response['description'] += ' Redirect; redirectLocation in the fixture is an extracted header, not a JSON body.'
                response['headers'] = {'Location': {'description': 'Observed redirect destination; do not assume redirects are safe to follow with credentials.',
                                                   'schema': {'type': 'string'}}}
                response['x-normalized-capture-schema'] = ref(o['responseSchema'])
            else:
                response['content'] = {'application/json': {'schema': ref(o['responseSchema'])}}
                response['x-media-type-evidence'] = 'JSON encoding documented in PROTOCOL.md; response headers are absent from normalized samples.'
            op['responses'][str(status)] = response
        op['responses']['default'] = {'description': 'Unobserved response. Status, media type and body shape are unknown.',
                                       'x-evidence': {'level': 'unknown'}}
        if o['path'] == '/v2/auth/verify/{token}':
            op['description'] += ' Authentication material is supplied in the path token despite security=[].'
        spec['paths'].setdefault(o['path'], {})[o['method'].lower()] = op

    known = []
    for o in catalog:
        if o['operation']:
            known.append({'name': o['operation'], 'kind': o['operationKind'],
                          'documents': ['./' + p for p in o['queryFiles']],
                          'authRoles': o['authRoles'], 'evidence': evidence(o)})
    known.append({
        'name': 'CancelReservation', 'kind': 'mutation', 'authRoles': ['member'],
        'documents': ['../api-client/swift/Sources/PushPress/Queries/CancelReservation.graphql'],
        'evidence': {'level': 'vendor-source-and-live-verified', 'coverage': 'one-early-cancellation',
                     'report': './CANCELLATION.md', 'date': '2026-12-06',
                     'limitations': ['Not in the original capture catalog.', 'No late cancellation or waitlist removal verified.']},
        'variablesSchema': {'type': 'object', 'properties': {'reservationId': {'type': 'string'}},
                            'required': ['reservationId'],
                            'description': 'Required String variable established by the vendor GraphQL document.'},
    })
    spec['components']['schemas']['GraphQLRequest'] = {
        'type': 'object', 'properties': {'query': {'type': 'string'}, 'operationName': {'type': ['string', 'null']},
                                       'variables': {'type': ['object', 'null'], 'additionalProperties': True}},
        'required': ['query'], 'additionalProperties': True,
        'description': 'Observed single-document POST transport, generalized using GraphQL conventions. '
                       'operationName is needed to select among multiple operations; this cross-field rule is not enforced here. '
                       'Persisted queries and batching are unverified. Variables depend on the selected operation.',
        'x-evidence': {'level': 'observed-and-generalized', 'coverage': 'transport-envelope-only'},
    }
    spec['components']['schemas']['GraphQLResponse'] = {
        'type': 'object', 'properties': {
            'data': {'type': ['object', 'null'], 'additionalProperties': True},
            'errors': {'type': 'array', 'items': {'type': 'object', 'properties': {'message': {'type': 'string'}},
                                                'additionalProperties': True}},
            'extensions': {'type': 'object', 'additionalProperties': True}}, 'additionalProperties': True,
        'description': 'Deliberately permissive GraphQL envelope, not a complete GraphQL schema or success validator. '
                       'HTTP 200 may contain errors; inspect errors and reconcile writes. Known response snapshots are linked per operation.',
        'x-evidence': {'level': 'observed-and-generalized', 'coverage': 'transport-envelope-only'},
    }
    spec['paths']['/v2/graph/graphql'] = {'post': {
        'operationId': 'coreGraphQL', 'summary': 'Core GraphQL queries and mutations', 'tags': ['GraphQL'],
        'description': 'One HTTP endpoint serves all listed GraphQL operations. They are not separate HTTP paths. '
                       'The operation documents and snapshot schemas are partial evidence, not an SDL schema. '
                       'Both public and member bearer contexts were observed; choose the context appropriate to the operation. '
                       'Mutations can book, cancel or otherwise change account state; this description is not authorization to execute them.',
        'x-evidence': {'level': 'captured-with-supplement', 'coverage': 'partial', 'fullGraphQLSchema': 'unknown'},
        'x-observed-auth-roles': ['member', 'public'], 'x-graphql-operations': known,
        'requestBody': {'required': True, 'description': 'Single JSON GraphQL request; batching/persisted queries are not established.',
                        'content': {'application/json': {'schema': {'$ref': '#/components/schemas/GraphQLRequest'}}}},
        'responses': {
            '200': {'description': 'GraphQL response; HTTP success does not imply operation success.',
                    'content': {'application/json': {'schema': {'$ref': '#/components/schemas/GraphQLResponse'}}}},
            'default': {'description': 'Unobserved HTTP response; status and body shape unknown.', 'x-evidence': {'level': 'unknown'}},
        },
    }}
    return spec


def render():
    return '# Generated by tools/generate_openapi.py; see OPENAPI.md.\n' + yaml.safe_dump(generate(), sort_keys=False, allow_unicode=True, width=110)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check', action='store_true', help='Fail if openapi.yaml differs from the generated view')
    args = parser.parse_args()
    target = ROOT / 'openapi.yaml'
    result = render()
    if args.check:
        if not target.exists() or target.read_text() != result:
            raise SystemExit('openapi.yaml is stale; run tools/generate_openapi.py')
        print('OpenAPI generation is reproducible.')
    else:
        target.write_text(result)
        print('Wrote', target.name)


if __name__ == '__main__':
    main()
