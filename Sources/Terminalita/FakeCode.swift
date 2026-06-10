/// The completely fictional "source code" revealed as keys are pressed.
/// It loops forever; edit freely — anything pasted here becomes what the
/// terminal appears to type.
enum FakeCode {
    static let source = """
    #include <mainframe/uplink.h>
    #include <crypto/quantum_cipher.h>

    static uint64_t session_key = 0xDEADBEEFCAFE42;

    int breach_firewall(node_t *node, int depth) {
        if (depth > MAX_PROXY_HOPS) return TRACE_RISK;
        packet_t probe = forge_packet(node->addr, session_key);
        if (send_probe(&probe) == PORT_OPEN) {
            log_event("port %d responding", probe.port);
            return tunnel_through(node, depth + 1);
        }
        rotate_proxy(node);
        return breach_firewall(node, depth + 1);
    }

    void decrypt_block(uint8_t *block, size_t len) {
        for (size_t i = 0; i < len; i++) {
            block[i] ^= keystream_next() & 0xFF;
            entropy_feed(block[i]);
        }
        checksum_verify(block, len);
    }

    def crack_mainframe(target, wordlist):
        token = handshake(target, spoof_mac=True)
        for attempt, key in enumerate(wordlist):
            digest = sha512(key + token.salt)
            if timing_safe_compare(digest, token.hash):
                print(f"[+] key accepted after {attempt} tries")
                return open_root_shell(target, key)
            jitter_sleep(0.003)
        raise AccessDenied("rotating to rainbow tables")

    class ProxyChain:
        def __init__(self, relays):
            self.relays = shuffle(relays)
            self.cloak = GhostCloak(level=7)

        def route(self, payload):
            for relay in self.relays:
                payload = relay.wrap(payload, ttl=64)
                if relay.trace_detected():
                    self.cloak.engage()
                    self.relays.rotate()
            return payload

    0x00F0: 4A 6F 75 72 6E 65 79 20  74 6F 20 74 68 65 20 63
    0x0100: 65 6E 74 65 72 20 6F 66  20 74 68 65 20 6D 61 69
    0x0110: 6E 66 72 61 6D 65 2E 2E  2E 20 37 25 20 63 6F 6D
    0x0120: 70 6C 65 74 65 2E 20 48  6F 6C 64 20 74 69 67 68

    SELECT secret_codes.* FROM vault
      JOIN clearance ON clearance.level >= 9
      WHERE vault.lock = 'OPEN'
      ORDER BY shininess DESC LIMIT 1337;

    fn spoof_satellite(link: &mut Uplink) -> Result<Orbit, Trace> {
        link.frequency.hop(rand_band());
        let burst = Burst::new(link.encode(b"hello, world"));
        match link.transmit(burst) {
            Ok(echo) => Ok(Orbit::locked(echo.delay_ms)),
            Err(_) => {
                link.cloak();
                Err(Trace::Evaded)
            }
        }
    }

    while uplink.active:
        frame = capture_next_frame(promiscuous=True)
        if frame.matches(SIGNATURE_MAINFRAME):
            inject(frame, payload=OVERRIDE_SEQUENCE)
            log.info("override accepted, lattice unlocked")
        elif frame.flagged:
            scrambler.burst(frame.origin)

    int main(int argc, char **argv) {
        uplink_t *link = uplink_open("mainframe.local", PORT_GHOST);
        if (!link) panic("uplink refused — check satellite");
        while (breach_firewall(link->entry, 0) != ROOT_SHELL) {
            rotate_session_key(&session_key);
            cloak_recalibrate();
        }
        printf("root shell opened. be nice.\\n");
        return launch_console(link);
    }

    """
}
