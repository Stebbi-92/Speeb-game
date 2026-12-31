#!/usr/bin/env bash
# The "complete" gate's long co-op soak (Gameplay bible 15): tools/soak_test.sh run long, with the road ledger on.
# A headless host and BOTS bots (default 2) play for SOAK_MIN minutes (default 45: a new dawn every 90 s, so some
# thirty world days, the ledger soak's length). Passes when soak_test.sh passes, and at the end every bot agrees
# with the host on the day, the weather and every townsperson's day, and the host's ledger lost or doubled nothing.
# Usage: SOAK_MIN=45 BOTS=2 bash tools/gate_soak.sh
cd "$(dirname "$0")/.."
SOAK_GATE=1 SOAK_MIN=${SOAK_MIN:-45} BOTS=${BOTS:-2} PORT=${PORT:-24660} bash tools/soak_test.sh
