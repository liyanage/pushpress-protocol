import json
import re
from pathlib import Path

from jsonschema import Draft202012Validator


ROOT = Path(__file__).resolve().parents[1]


def load(relative):
    return json.loads((ROOT / relative).read_text())


def check_credentials(value, key=''):
    if isinstance(value, dict):
        for child_key, child in value.items():
            check_credentials(child, child_key)
    elif isinstance(value, list):
        for child in value:
            check_credentials(child, key)
    elif isinstance(value, str):
        assert not re.search(r'eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+', value), 'JWT found in fixture'
        assert not re.search(r'\b(?:gh[pousr]_|github_pat_|sk_live_|pk_live_|cus_|pm_|seti_|pi_)[A-Za-z0-9_]{8,}', value), 'Credential or payment reference found in fixture'
        if key.lower() in ('password', 'accesstoken', 'refreshtoken', 'publictoken', 'jwt', 'jwtparam', 'clientsecret', 'authorization', 'token-display', 'apicustomerreference', 'apipaymentreference', 'fingerprint', 'billinglastfour', 'billingexpmonth', 'billingexpyear'):
            assert not value or 'REDACTED' in value or '_ACCESS_TOKEN]' in value, f'Unexpected credential value for {key}'


def main():
    catalog = load('catalog.json')['operations']
    count = 0
    for operation in catalog:
        request_schema = load(operation['requestSchema'])
        response_schema = load(operation['responseSchema'])
        Draft202012Validator.check_schema(request_schema)
        Draft202012Validator.check_schema(response_schema)
        request_validator = Draft202012Validator(request_schema)
        response_validator = Draft202012Validator(response_schema)
        examples = load(operation['examples'])
        check_credentials(examples)
        assert len(examples['samples']) == operation['count']
        for sample in examples['samples']:
            request = {k: sample['request'][k] for k in ('pathParameters', 'query', 'body')}
            request_validator.validate(request)
            response_validator.validate(sample['response']['body'])
            assert sample['evidence']['flowId'] in {e['flowId'] for e in operation['evidence']}
            count += 1
        for filename in operation.get('queryFiles', []):
            assert (ROOT / filename).is_file(), filename
    for document in ROOT.glob('*.md'):
        for link in re.findall(r'\]\(([^)]+)\)', document.read_text()):
            if '://' in link or link.startswith('#'):
                continue
            assert (document.parent / link.split('#')[0]).exists(), f'Broken link in {document.name}: {link}'
    print(f'Validated {len(catalog)} operations, {len(catalog) * 2} schemas, and {count} request/response pairs; local file references and credential placeholders passed.')


if __name__ == '__main__':
    main()
