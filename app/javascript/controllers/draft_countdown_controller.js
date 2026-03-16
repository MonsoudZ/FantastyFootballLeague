import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["clock", "status", "submit"]
  static values = {
    deadlineAt: String,
    refreshUrl: String
  }

  connect() {
    if (!this.hasDeadlineAtValue) return

    this.deadlineAt = new Date(this.deadlineAtValue)
    if (Number.isNaN(this.deadlineAt.getTime())) return

    this.expired = false
    this.refreshAttempts = 0
    this.tick()
    this.intervalId = setInterval(() => this.tick(), 1000)
  }

  disconnect() {
    this.clearTimers()
  }

  tick() {
    const remainingMs = this.deadlineAt.getTime() - Date.now()

    if (remainingMs <= 0) {
      this.renderExpired()
      return
    }

    this.renderRemaining(remainingMs)
  }

  renderRemaining(remainingMs) {
    const label = this.formatDuration(remainingMs)
    this.clockTargets.forEach((element) => {
      element.textContent = label
    })
    this.toggleSubmitState(false)

    if (this.hasStatusTarget) {
      this.statusTarget.textContent = `Clock running: ${label} remaining`
    }
  }

  renderExpired() {
    this.clockTargets.forEach((element) => {
      element.textContent = "00:00"
    })
    this.toggleSubmitState(true)

    if (this.hasStatusTarget) {
      this.statusTarget.textContent = "Clock expired. Waiting for auto action..."
    }

    if (this.expired) return

    this.expired = true
    this.scheduleRefresh()
  }

  toggleSubmitState(disabled) {
    this.submitTargets.forEach((button) => {
      button.disabled = disabled
    })
  }

  formatDuration(remainingMs) {
    const totalSeconds = Math.max(0, Math.ceil(remainingMs / 1000))
    const hours = Math.floor(totalSeconds / 3600)
    const minutes = Math.floor((totalSeconds % 3600) / 60)
    const seconds = totalSeconds % 60

    if (hours > 0) {
      return `${this.pad(hours)}:${this.pad(minutes)}:${this.pad(seconds)}`
    }

    return `${this.pad(minutes)}:${this.pad(seconds)}`
  }

  pad(number) {
    return String(number).padStart(2, "0")
  }

  scheduleRefresh() {
    this.refreshTimerId = setTimeout(() => this.refreshNow(), 1200)
    this.retryTimerId = setInterval(() => {
      if (this.refreshAttempts >= 3) {
        clearInterval(this.retryTimerId)
        return
      }

      this.refreshNow()
    }, 5000)
  }

  refreshNow() {
    this.refreshAttempts += 1
    const url = this.hasRefreshUrlValue ? this.refreshUrlValue : window.location.href

    if (window.Turbo?.visit) {
      window.Turbo.visit(url, { action: "replace" })
    } else {
      window.location.assign(url)
    }
  }

  clearTimers() {
    if (this.intervalId) clearInterval(this.intervalId)
    if (this.refreshTimerId) clearTimeout(this.refreshTimerId)
    if (this.retryTimerId) clearInterval(this.retryTimerId)
  }
}
