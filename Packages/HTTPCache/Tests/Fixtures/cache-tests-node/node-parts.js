// The parts of Node that cache-tests' server (server.js) uses, over what CacheTestServer gives
// this script: now(), the test clock in milliseconds, and advance(milliseconds), which moves it.

const clock = { now, advance }

Date.now = () => clock.now()

globalThis.console = { log () {} }

// A pause moves the test clock instead of waiting.
globalThis.setTimeout = (callback, milliseconds, ...args) => {
  clock.advance(milliseconds)
  callback(...args)
}

// http.ServerResponse: header names keep the case they were set with, and are matched without it.
class ServerResponse {
  #fields = new Map()
  #isHead

  constructor ({ method }) {
    this.#isHead = method === 'HEAD'
  }

  statusCode = 200
  statusMessage = ''
  body = ''
  isDisconnected = false
  socket = { destroy: () => { this.isDisconnected = true } }

  setHeader (name, value) {
    this.#fields.set(name.toLowerCase(), [name, value])
  }

  getHeader (name) {
    return this.#fields.get(name.toLowerCase())?.[1]
  }

  hasHeader (name) {
    return this.#fields.has(name.toLowerCase())
  }

  getHeaders () {
    return Object.fromEntries(Array.from(this.#fields, ([name, [, value]]) => [name, value]))
  }

  writeHead (statusCode, headers) {
    this.statusCode = statusCode
    for (const [name, value] of Object.entries(headers)) this.setHeader(name, value)
  }

  // Fetch skips interim responses.
  writeProcessing () {}

  writeEarlyHints () {}

  // The answer to HEAD has no body, whatever is written.
  write (text) {
    if (!this.#isHead) this.body += text
  }

  end (text = '') {
    this.write(text)
  }

  // What goes over the network: a field line for each of a header's values.
  get sent () {
    const fields = Array.from(this.#fields.values())
    return {
      status: this.statusCode,
      statusMessage: this.statusMessage,
      headers: fields.flatMap(([name, value]) => [value].flat().map(item => [name, String(item)])),
      body: this.body,
      isDisconnected: this.isDisconnected
    }
  }
}

// What CacheTestServer calls.
globalThis.configure = (uuid, requests) => {
  cacheTestServer.setConfig(uuid, JSON.parse(requests))
}

globalThis.respond = (uuid, received) => {
  const request = JSON.parse(received)
  const response = new ServerResponse(request)
  cacheTestServer.handleTest([uuid], request, response)
  return JSON.stringify(response.sent)
}

globalThis.state = uuid => JSON.stringify(cacheTestServer.stash.get(uuid) ?? [])
