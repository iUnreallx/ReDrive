package io.github.iunreallx.redrive

internal object StartupPolicy {
    fun chooseSkia(api: Int, previousSkia: Boolean, crashed: Boolean, count: Int): Boolean {
        if (api < 29) return false
        if (previousSkia) return !crashed
        return crashed && count >= (if (api == 29) 2 else 1)
    }
}
