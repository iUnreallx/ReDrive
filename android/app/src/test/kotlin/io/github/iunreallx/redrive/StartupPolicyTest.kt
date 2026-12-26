package io.github.iunreallx.redrive

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class StartupPolicyTest {
    @Test fun android9NeverForcesSkia() {
        assertFalse(StartupPolicy.chooseSkia(28, false, true, 2))
    }

    @Test fun android10WaitsAfterFirstCrash() {
        assertFalse(StartupPolicy.chooseSkia(29, false, true, 1))
    }

    @Test fun android10FallsBackAfterSecondCrash() {
        assertTrue(StartupPolicy.chooseSkia(29, false, true, 2))
    }

    @Test fun noCrashKeepsDefaultRenderer() {
        assertFalse(StartupPolicy.chooseSkia(30, false, false, 0))
    }

    @Test fun android11FallsBackAfterOneNativeCrash() {
        assertTrue(StartupPolicy.chooseSkia(30, false, true, 1))
    }

    @Test fun successfulFallbackPersists() {
        assertTrue(StartupPolicy.chooseSkia(36, true, false, 0))
    }

    @Test fun failedFallbackReturnsToDefaultRenderer() {
        assertFalse(StartupPolicy.chooseSkia(36, true, true, 1))
    }
}
