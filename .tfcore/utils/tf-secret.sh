#!/usr/bin/env bash
# tf-secret.sh — the one way an agent hands a secret to a program: by its key in the test settings file, never by its
# value (owner, 30 Nov 2026: AstroLyfe's run printed the first characters of keys and passwords into the conversation).
#
#   bash .tfcore/utils/tf-secret.sh --env PGPASSWORD=Db:Password -- psql -h localhost -U postgres -c "select 1"
#   bash .tfcore/utils/tf-secret.sh --stdin Registry:Token -- docker login -u me --password-stdin registry.example
#   bash .tfcore/utils/tf-secret.sh -- some-tool --user admin --password "{{Verify:Login:Password}}"
#
# The value goes into the program's environment, its standard input or an argument; everything the program prints is
# masked (****). A key the owner has not filled stops the command with exit 3, naming the key and the file. The run
# guard reads the command after `--` like any other command. The reading and masking are .tfcore/utils/tf-secret.py.
exec python3 "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/tf-secret.py" "$@"
