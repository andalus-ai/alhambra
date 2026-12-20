

## Restaurant host selection (M53)

The Restaurant spatial domain is owned by `modules/fnb/ky_restaurant`, but the
repository does not yet establish a durable application host for its layout
aggregate. The legacy `modules/fnb/restaurant` integration persists workspace
preferences only; it is not a layout repository. See
[LAYOUT_COLLABORATION_HOST_SELECTION_M53.md](../docs/LAYOUT_COLLABORATION_HOST_SELECTION_M53.md)
for the consumer trace, infrastructure reuse audit and M54 implementation gate.
Do not create a database adapter until the deployed host's trusted identity,
spatial save path, asset repository, transaction/migration owner and outbox
have been traced.
