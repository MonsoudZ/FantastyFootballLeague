import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = {
    reorderUrl: String
  }

  connect() {
    this.draggingRow = null
    this.dropBefore = true
    this.originalOrderSignature = null
    this.activeTouchId = null
    this.boundTouchMove = this.touchmove.bind(this)
    this.boundTouchEnd = this.touchend.bind(this)
  }

  disconnect() {
    this.removeTouchListeners()
  }

  dragstart(event) {
    const row = event.currentTarget
    this.startDragging(row)

    if (event.dataTransfer) {
      event.dataTransfer.effectAllowed = "move"
      event.dataTransfer.setData("text/plain", row.dataset.entryId)
    }
  }

  dragend() {
    this.clearDropIndicators()
    this.finishDragging()
  }

  dragover(event) {
    event.preventDefault()
    const row = event.currentTarget
    if (!this.canReorderAgainst(row)) return

    const midpoint = row.getBoundingClientRect().top + (row.offsetHeight / 2)
    this.dropBefore = event.clientY < midpoint

    this.clearDropIndicators()
    row.classList.add(this.dropBefore ? "queue-row--drop-before" : "queue-row--drop-after")
  }

  drop(event) {
    event.preventDefault()
    const row = event.currentTarget
    if (!this.canReorderAgainst(row)) return

    this.repositionDraggingRow(row)
    this.submitIfOrderChanged(row.dataset.teamId)
  }

  dragoverBody(event) {
    event.preventDefault()
  }

  dropBody(event) {
    event.preventDefault()
    const tbody = event.currentTarget
    if (!this.draggingRow) return
    if (tbody.dataset.teamId !== this.draggingRow.dataset.teamId) return
    if (event.target.closest("tr[data-entry-id]")) return

    tbody.appendChild(this.draggingRow)
    this.submitIfOrderChanged(tbody.dataset.teamId)
  }

  touchstart(event) {
    if (!event.touches || event.touches.length !== 1) return

    const row = event.currentTarget.closest("tr[data-entry-id]")
    if (!row) return

    this.startDragging(row)
    this.activeTouchId = event.touches[0].identifier
    this.addTouchListeners()
    event.preventDefault()
  }

  touchmove(event) {
    if (!this.draggingRow) return

    const touch = this.findTouch(event.touches)
    if (!touch) return

    event.preventDefault()

    const hoveredRow = document.elementFromPoint(touch.clientX, touch.clientY)?.closest("tr[data-entry-id]")
    if (!this.canReorderAgainst(hoveredRow)) {
      this.clearDropIndicators()
      return
    }

    const midpoint = hoveredRow.getBoundingClientRect().top + (hoveredRow.offsetHeight / 2)
    this.dropBefore = touch.clientY < midpoint

    this.clearDropIndicators()
    hoveredRow.classList.add(this.dropBefore ? "queue-row--drop-before" : "queue-row--drop-after")
    this.repositionDraggingRow(hoveredRow)
  }

  touchend(event) {
    if (!this.draggingRow) return

    const endedTouch = this.findTouch(event.changedTouches)
    const stillActive = this.findTouch(event.touches)
    if (!endedTouch && stillActive) return

    const teamId = this.draggingRow.dataset.teamId
    this.removeTouchListeners()
    this.submitIfOrderChanged(teamId)
  }

  touchcancel(event) {
    this.touchend(event)
  }

  submitIfOrderChanged(teamId) {
    this.clearDropIndicators()

    const orderedEntryIds = this.orderedEntryIdsForTeam(teamId)
    const nextSignature = orderedEntryIds.join(",")
    const unchanged = nextSignature === this.originalOrderSignature

    this.finishDragging()

    if (unchanged) return

    this.submitReorder(teamId, orderedEntryIds)
  }

  orderedEntryIdsForTeam(teamId) {
    const tbody = this.element.querySelector(`tbody[data-team-id="${teamId}"]`)
    if (!tbody) return []

    return Array.from(tbody.querySelectorAll("tr[data-entry-id]")).map((row) => row.dataset.entryId)
  }

  orderSignatureForTeam(teamId) {
    return this.orderedEntryIdsForTeam(teamId).join(",")
  }

  submitReorder(teamId, orderedEntryIds) {
    if (!this.hasReorderUrlValue || orderedEntryIds.length === 0) return

    const form = document.createElement("form")
    form.method = "post"
    form.action = this.reorderUrlValue
    form.style.display = "none"

    const csrfToken = document.querySelector("meta[name='csrf-token']")?.content
    if (csrfToken) {
      form.appendChild(this.hiddenInput("authenticity_token", csrfToken))
    }

    form.appendChild(this.hiddenInput("auto_pick_queue_entry[fantasy_team_id]", teamId))
    orderedEntryIds.forEach((entryId) => {
      form.appendChild(this.hiddenInput("auto_pick_queue_entry[ordered_entry_ids][]", entryId))
    })

    document.body.appendChild(form)
    form.requestSubmit()
  }

  hiddenInput(name, value) {
    const input = document.createElement("input")
    input.type = "hidden"
    input.name = name
    input.value = value
    return input
  }

  clearDropIndicators() {
    this.element
      .querySelectorAll(".queue-row--drop-before, .queue-row--drop-after")
      .forEach((row) => {
        row.classList.remove("queue-row--drop-before", "queue-row--drop-after")
      })
  }

  startDragging(row) {
    this.draggingRow = row
    this.dropBefore = true
    this.originalOrderSignature = this.orderSignatureForTeam(row.dataset.teamId)
    row.classList.add("queue-row--dragging")
  }

  finishDragging() {
    if (this.draggingRow) {
      this.draggingRow.classList.remove("queue-row--dragging")
    }

    this.draggingRow = null
    this.originalOrderSignature = null
    this.activeTouchId = null
  }

  canReorderAgainst(row) {
    if (!this.draggingRow || !row) return false
    if (row.dataset.teamId !== this.draggingRow.dataset.teamId) return false
    if (row.dataset.entryId === this.draggingRow.dataset.entryId) return false

    true
  }

  repositionDraggingRow(row) {
    if (this.dropBefore) {
      row.parentNode.insertBefore(this.draggingRow, row)
    } else {
      row.parentNode.insertBefore(this.draggingRow, row.nextSibling)
    }
  }

  addTouchListeners() {
    this.removeTouchListeners()
    window.addEventListener("touchmove", this.boundTouchMove, { passive: false })
    window.addEventListener("touchend", this.boundTouchEnd)
    window.addEventListener("touchcancel", this.boundTouchEnd)
  }

  removeTouchListeners() {
    window.removeEventListener("touchmove", this.boundTouchMove)
    window.removeEventListener("touchend", this.boundTouchEnd)
    window.removeEventListener("touchcancel", this.boundTouchEnd)
  }

  findTouch(touchList) {
    if (this.activeTouchId === null || !touchList) return null

    return Array.from(touchList).find((touch) => touch.identifier === this.activeTouchId) || null
  }
}
