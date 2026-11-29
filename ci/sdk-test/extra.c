/* A static archive that libgreet.so (greet.swift) calls into, linked next to the
 * static Swift runtime: libgreet.so has to keep exporting its symbol. */
int extra_answer(void)
{
    return 42;
}
