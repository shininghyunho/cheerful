package com.shininghyunho.cheerful

import android.animation.Animator
import android.animation.AnimatorListenerAdapter
import android.animation.ValueAnimator
import android.graphics.Insets
import android.os.Build
import android.view.Window
import android.view.WindowInsets
import android.view.WindowInsetsAnimationControlListener
import android.view.WindowInsetsAnimationController
import android.view.animation.PathInterpolator
import androidx.annotation.RequiresApi
import io.flutter.plugin.common.MethodChannel

private const val DURATION_MS = 600L

/**
 * 키보드를 시스템보다 천천히 내린다.
 *
 * Android는 키보드의 위치를 매 프레임 Flutter에도 알려주므로, 화면도 키보드와 함께 내려간다.
 */
@RequiresApi(Build.VERSION_CODES.R)
class SlowKeyboard(private val window: Window) : WindowInsetsAnimationControlListener {
    /** 내리는 중일 때만 값이 있다. */
    private var result: MethodChannel.Result? = null
    private var animator: ValueAnimator? = null
    private var reopening = false

    /** 다 내려가면 true, 도중에 [reopen]으로 되돌렸으면 false를 돌려준다. */
    fun hide(result: MethodChannel.Result) {
        if (this.result != null) {
            result.success(false)
            return
        }
        val insets = window.decorView.rootWindowInsets
        val controller = window.insetsController
        // 이미 닫혔거나, 화면 위에 떠 있어서 내릴 높이가 없는 키보드.
        if (insets == null || controller == null ||
            insets.getInsets(WindowInsets.Type.ime()).bottom == 0
        ) {
            result.success(true)
            return
        }
        this.result = result
        reopening = false
        controller.controlWindowInsetsAnimation(
            WindowInsets.Type.ime(),
            DURATION_MS,
            null,
            null,
            this,
        )
    }

    /** 내려가던 키보드를 지금 위치에서 다시 올린다. */
    fun reopen() {
        if (result == null || reopening) return
        reopening = true
        animator?.reverse()
    }

    override fun onReady(controller: WindowInsetsAnimationController, types: Int) {
        if (reopening) {
            controller.finish(true)
            return
        }
        val shown = controller.shownStateInsets.bottom
        val hidden = controller.hiddenStateInsets.bottom
        animator = ValueAnimator.ofInt(shown, hidden).apply {
            duration = DURATION_MS
            interpolator = PathInterpolator(0.45f, 0f, 0.2f, 1f)
            addUpdateListener {
                if (controller.isCancelled) return@addUpdateListener
                val bottom = it.animatedValue as Int
                controller.setInsetsAndAlpha(Insets.of(0, 0, 0, bottom), 1f, it.animatedFraction)
            }
            addListener(object : AnimatorListenerAdapter() {
                override fun onAnimationEnd(animation: Animator) {
                    if (!controller.isCancelled) controller.finish(reopening)
                }
            })
        }
        animator?.start()
    }

    override fun onFinished(controller: WindowInsetsAnimationController) = answer()

    /** 앱을 벗어나는 등의 이유로 시스템이 키보드를 가져갔다. */
    override fun onCancelled(controller: WindowInsetsAnimationController?) {
        animator?.cancel()
        answer()
    }

    private fun answer() {
        animator = null
        result?.success(!reopening)
        result = null
    }
}
