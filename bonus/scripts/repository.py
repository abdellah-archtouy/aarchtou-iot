#!/usr/bin/env python3
"""Seed GitLab manifests or commit a v1/v2 change using a short-lived API token."""
import json
import pathlib
import re
import sys
import urllib.error
import urllib.parse
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parents[2]
BASE = 'http://localhost:8081/api/v4'
PROJECT = 'root/aarchtou-iot'


def main():
    mode, token_path = sys.argv[1:3]
    token = pathlib.Path(token_path).read_text().strip().splitlines()[-1]

    def api(method, path, body=None):
        data = None if body is None else json.dumps(body).encode()
        request = urllib.request.Request(BASE + path, data=data, method=method,
                                         headers={'PRIVATE-TOKEN': token, 'Content-Type': 'application/json'})
        with urllib.request.urlopen(request, timeout=120) as response:
            payload = response.read()
            return json.loads(payload) if payload else None

    try:
        try:
            project = api('GET', '/projects/' + urllib.parse.quote(PROJECT, safe=''))
        except urllib.error.HTTPError as error:
            if error.code != 404:
                raise
            project = api('POST', '/projects', {'name': 'aarchtou-iot', 'path': 'aarchtou-iot',
                                               'visibility': 'public', 'initialize_with_readme': True,
                                               'default_branch': 'main'})
        project_id = project['id']
        actions = []
        if mode == 'seed':
            for name in ('deployment.yaml', 'service.yaml'):
                content = (ROOT / 'p3/confs/app' / name).read_text()
                path = 'manifests/' + name
                try:
                    existing = api('GET', f'/projects/{project_id}/repository/files/' + urllib.parse.quote(path, safe='') + '?ref=main')
                except urllib.error.HTTPError as error:
                    if error.code != 404:
                        raise
                    existing = None
                if existing is not None:
                    # Do not reset an existing version when rerunning setup.
                    continue
                actions.append({'action': 'create', 'file_path': path, 'content': content})
            message = 'Add Kubernetes playground manifests'
        elif mode in ('v1', 'v2'):
            path = 'manifests/deployment.yaml'
            import base64
            file = api('GET', f'/projects/{project_id}/repository/files/' + urllib.parse.quote(path, safe='') + '?ref=main')
            content = base64.b64decode(file['content']).decode()
            updated = re.sub(r'wil42/playground:v[12]', 'wil42/playground:' + mode, content)
            if updated != content:
                actions.append({'action': 'update', 'file_path': path, 'content': updated,
                                'last_commit_id': file['last_commit_id']})
            message = 'Deploy playground ' + mode
        else:
            raise ValueError('Expected seed, v1 or v2')
        if actions:
            commit = api('POST', f'/projects/{project_id}/repository/commits',
                         {'branch': 'main', 'commit_message': message, 'actions': actions})
            print('GitLab commit:', commit['short_id'], message)
        else:
            print('GitLab repository already has the requested configuration.')
    finally:
        # Revoke even when project creation or a commit fails.
        api('DELETE', '/personal_access_tokens/self')


if __name__ == '__main__':
    try:
        main()
    except urllib.error.HTTPError as error:
        print(f'GitLab API failed: HTTP {error.code}: {error.read().decode()}', file=sys.stderr)
        sys.exit(1)
