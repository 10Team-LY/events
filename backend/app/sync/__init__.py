# Sync application package
default_app_config = 'sync.apps.SyncConfig'


def __getattr__(name):
    if name in ('build_mutation_envelope', 'create_mutation_envelope_for_instances'):
        from .envelope import build_mutation_envelope, create_mutation_envelope_for_instances
        return locals()[name]
    if name == 'MutationEnvelopeMixin':
        from .mixins import MutationEnvelopeMixin
        return MutationEnvelopeMixin
    if name in ('get_idempotency_key', 'check_idempotency', 'record_idempotency'):
        from .idempotency import get_idempotency_key, check_idempotency, record_idempotency
        return locals()[name]
    if name == 'validate_bulk_ids':
        from .bulk import validate_bulk_ids
        return validate_bulk_ids
    raise AttributeError(f"module {__name__!r} has no attribute {name!r}")


__all__ = [
    'build_mutation_envelope',
    'create_mutation_envelope_for_instances',
    'MutationEnvelopeMixin',
    'get_idempotency_key',
    'check_idempotency',
    'record_idempotency',
    'validate_bulk_ids',
]
