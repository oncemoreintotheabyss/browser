// https://github.com/http-tests/cache-tests at 3942fbfe1f6d23406e55b4120cde61da98080539: its server's
// modules as one plain script, made by script/export-cache-tests. Do not edit.
'use strict'

const modules = {}

modules['test-engine/lib/defines.mjs'] = (() => {
const noBodyStatus = new Set([204, 304])

const dateHeaders = new Set(['date', 'expires', 'last-modified', 'if-modified-since', 'if-unmodified-since'])

const locationHeaders = new Set(['location', 'content-location'])

// https://fetch.spec.whatwg.org/#forbidden-response-header-name
const forbiddenResponseHeaders = new Set(['set-cookie', 'set-cookie2'])

// headers to skip when checking response_headers (not expected)
const skipResponseHeaders = new Set(['date'])

// headers added by the harness itself; not interesting in traces
const harnessHeaders = new Set(['test-id', 'test-name', 'req-num', 'server-base-url', 'client-request-count', 'server-now', 'request-numbers'])

// colours for console
const RED = '\x1b[31m'
const GREEN = '\x1b[32m'
const BLUE = '\x1b[34m'
const NC = '\x1b[0m'

// mime types for server
const mimeTypes = {
  html: 'text/html',
  jpeg: 'image/jpeg',
  jpg: 'image/jpeg',
  png: 'image/png',
  js: 'application/javascript',
  mjs: 'application/javascript',
  css: 'text/css'
}
return { noBodyStatus, dateHeaders, locationHeaders, forbiddenResponseHeaders, skipResponseHeaders, harnessHeaders, RED, GREEN, BLUE, NC, mimeTypes }
})()

modules['test-engine/lib/utils.mjs'] = (() => {
function AssertionError (options) {
  this.name = 'Assertion'
  this.message = options.message
}

function SetupError (options) {
  this.name = 'Setup'
  this.message = options.message
}

function assert (isSetup, expr, message) {
  if (expr) return
  if (isSetup) {
    throw new SetupError({ message })
  } else {
    throw new AssertionError({ message })
  }
}

function token () {
  return [toHex(randInt(32), 8),
    toHex(randInt(16), 4),
    toHex(0x4000 | randInt(12), 4),
    toHex(0x8000 | randInt(14), 4),
    toHex(randInt(48), 12)].join('-')
}

function randInt (bits) {
  if (bits < 1 || bits > 53) {
    throw new TypeError()
  } else {
    if (bits >= 1 && bits <= 30) {
      return 0 | ((1 << bits) * Math.random())
    } else {
      const high = (0 | ((1 << (bits - 30)) * Math.random())) * (1 << 30)
      const low = 0 | ((1 << 30) * Math.random())
      return high + low
    }
  }
}

function toHex (x, length) {
  let rv = x.toString(16)
  while (rv.length < length) {
    rv = '0' + rv
  }
  return rv
}

const rfc850day = {
  0: 'Sunday',
  1: 'Monday',
  2: 'Tuesday',
  3: 'Wednesday',
  4: 'Thursday',
  5: 'Friday',
  6: 'Saturday'
}

const rfc850month = {
  0: 'Jan',
  1: 'Feb',
  2: 'Mar',
  3: 'Apr',
  4: 'May',
  5: 'Jun',
  6: 'Jul',
  7: 'Aug',
  8: 'Sep',
  9: 'Oct',
  10: 'Nov',
  11: 'Dec'
}

function httpDate (now, deltaSecs, format) {
  const instant = new Date(now + (deltaSecs * 1000))
  if (format && format === 'rfc850') {
    const day = rfc850day[instant.getUTCDay()]
    const date = instant.getUTCDate().toString().padStart(2, '0')
    const month = rfc850month[instant.getUTCMonth()]
    const year = instant.getUTCFullYear().toString().slice(2)
    const hours = instant.getUTCHours().toString().padStart(2, '0')
    const mins = instant.getUTCMinutes().toString().padStart(2, '0')
    const secs = instant.getUTCSeconds().toString().padStart(2, '0')
    // Sunday, 06-Nov-94 08:49:37 GMT
    return `${day}, ${date}-${month}-${year} ${hours}:${mins}:${secs} GMT`
  }
  return instant.toGMTString()
}
return { AssertionError, SetupError, assert, token, httpDate }
})()

modules['test-engine/lib/header-fixup.mjs'] = (() => {
const { locationHeaders, dateHeaders } = modules['test-engine/lib/defines.mjs']
const { httpDate } = modules['test-engine/lib/utils.mjs']

function fixupHeader (header, respHeaders, reqConfig) {
  const headerName = header[0].toLowerCase()

  // Date headers
  const serverNow = parseInt(respHeaders['server-now'])
  if (dateHeaders.has(headerName) && Number.isInteger(header[1])) {
    let format
    if ('rfc850date' in reqConfig && reqConfig.rfc850date.includes(headerName)) {
      format = 'rfc850'
    }
    header[1] = httpDate(serverNow, header[1], format)
  }

  // Location headers
  const baseUrl = respHeaders['server-base-url']
  if (locationHeaders.has(headerName) && reqConfig.magic_locations) {
    if (header[1]) {
      header[1] = `${baseUrl}/${header[1]}`
    } else {
      header[1] = `${baseUrl}`
    }
  }

  return header
}
return { fixupHeader }
})()

modules['test-engine/server/utils.mjs'] = (() => {
const { BLUE, NC } = modules['test-engine/lib/defines.mjs']

function sendResponse (response, statusCode, message) {
  console.log(`SERVER WARNING: ${message}`)
  response.writeHead(statusCode, { 'Content-Type': 'text/plain' })
  response.write(`${message}\n`)
  response.end()
}

function getHeader (headers, headerName) {
  let result
  headers.forEach(header => {
    if (header[0].toLowerCase() === headerName.toLowerCase()) {
      result = header[1]
    }
  })
  return result
}

// stash for server state
const stash = new Map()

function setStash (key, value) {
  stash.set(key, value)
}

// configurations
const configs = new Map()

function setConfig (key, value) {
  configs.set(key, value)
}

function logRequest (request, reqNum) {
  console.log(`${BLUE}=== Server request ${reqNum}${NC}`)
  console.log(`    ${request.method} ${request.url}`)
  for (const [key, value] of Object.entries(request.headers)) {
    console.log(`    ${key}: ${value}`)
  }
  console.log('')
}

function logResponse (response, interimResponses, resNum) {
  console.log(`${BLUE}=== Server response ${resNum}${NC}`)
  if (response === 'disconnect') {
    console.log('    [ server disconnect ]')
  } else {
    for (const [statusCode, headers = []] of interimResponses) {
      console.log(`    HTTP ${statusCode}`)
      for (const [key, value] of headers) {
        console.log(`    ${key}: ${value}`)
      }
      console.log('')
    }
    console.log(`    HTTP ${response.statusCode} ${response.statusMessage}`)
    for (const [key, value] of Object.entries(response.getHeaders())) {
      console.log(`    ${key}: ${value}`)
    }
  }
  console.log('')
}
return { sendResponse, getHeader, stash, setStash, configs, setConfig, logRequest, logResponse }
})()

modules['test-engine/server/handle-test.mjs'] = (() => {
const { noBodyStatus } = modules['test-engine/lib/defines.mjs']
const { fixupHeader } = modules['test-engine/lib/header-fixup.mjs']
const { sendResponse, getHeader, configs, stash, setStash, logRequest, logResponse } = modules['test-engine/server/utils.mjs']

function handleTest (pathSegs, request, response) {
  // identify the desired configuration for this request
  const uuid = pathSegs[0]
  if (!uuid) {
    sendResponse(response, 404, `Config Not Found for ${uuid}`)
    return
  }
  const requests = configs.get(uuid)
  if (!requests) {
    sendResponse(response, 409, `Requests not found for ${uuid}`)
    return
  }

  const serverState = stash.get(uuid) || []
  const srvReqNum = serverState.length + 1
  const cliReqNum = parseInt(request.headers['req-num'])
  const reqNum = cliReqNum || srvReqNum
  const reqConfig = requests[reqNum - 1]

  if (!reqConfig) {
    sendResponse(response, 409, `${requests[0].id} config not found for request ${srvReqNum} (anticipating ${requests.length})`)
    return
  }
  if (reqConfig.dump) logRequest(request, srvReqNum)

  // response_pause
  if ('response_pause' in reqConfig) {
    setTimeout(continueHandleTest, reqConfig.response_pause * 1000, uuid, request, response, requests, serverState)
  } else {
    continueHandleTest(uuid, request, response, requests, serverState)
  }
}

function continueHandleTest (uuid, request, response, requests, serverState) {
  const srvReqNum = serverState.length + 1
  const cliReqNum = parseInt(request.headers['req-num'])
  const reqNum = cliReqNum || srvReqNum
  const reqConfig = requests[reqNum - 1]
  const previousConfig = requests[reqNum - 2]
  const now = Date.now()

  const interimResponses = reqConfig.interim_responses || []
  for (const [status, headers = []] of interimResponses) {
    if (status === 102) {
      response.writeProcessing()
    } else if (status === 103) {
      response.writeEarlyHints(Object.fromEntries(headers))
    } else {
      console.log(`ERROR: Sending ${status} is not yet supported`)
    }
  }

  // Determine what the response status should be
  let httpStatus = reqConfig.response_status || [200, 'OK']
  if ('expected_type' in reqConfig && reqConfig.expected_type.endsWith('validated')) {
    const previousLm = getHeader(previousConfig.response_headers, 'Last-Modified')
    if (previousLm && request.headers['if-modified-since'] === previousLm) {
      httpStatus = [304, 'Not Modified']
    }
    const previousEtag = getHeader(previousConfig.response_headers, 'ETag')
    if (previousEtag && request.headers['if-none-match'] === previousEtag) {
      httpStatus = [304, 'Not Modified']
    }
    if (httpStatus[0] !== 304) {
      httpStatus = [999, '304 Not Generated']
    }
  }
  response.statusCode = httpStatus[0]
  response.statusMessage = httpStatus[1]

  // header manipulation
  const responseHeaders = reqConfig.response_headers || []
  const savedHeaders = new Map()
  response.setHeader('Server-Base-Url', request.url)
  response.setHeader('Server-Request-Count', srvReqNum)
  response.setHeader('Client-Request-Count', cliReqNum)
  response.setHeader('Server-Now', now, 0)
  responseHeaders.forEach(header => {
    header = fixupHeader(header, response.getHeaders(), reqConfig)
    if (response.hasHeader(header[0])) {
      const currentVal = response.getHeader(header[0])
      if (typeof currentVal === 'string') {
        response.setHeader(header[0], [currentVal, header[1]])
      } else if (Array.isArray(currentVal)) {
        response.setHeader(header[0], currentVal.concat(header[1]))
      } else {
        console.log(`ERROR: Unanticipated header type of ${typeof currentVal} for ${header[0]}`)
      }
    } else {
      response.setHeader(header[0], header[1])
    }
    if (header.length < 3 || header[2] === true) {
      savedHeaders.set(header[0], response.getHeader(header[0]))
    }
  })

  if (!response.hasHeader('content-type')) {
    response.setHeader('Content-Type', 'text/plain')
  }

  // stash information about this request for the client
  serverState.push({
    request_num: cliReqNum,
    request_method: request.method,
    request_headers: request.headers,
    response_headers: Array.from(savedHeaders.entries()),
    response: describeResponse(response, reqConfig, interimResponses)
  })
  response.setHeader('Request-Numbers', serverState.map(item => item.request_num).join(' '))
  setStash(uuid, serverState)

  // Response body generation
  if ('disconnect' in reqConfig && reqConfig.disconnect) {
    // disconnect now because we want the state
    response.socket.destroy()
    response = 'disconnect'
  } else if (noBodyStatus.has(response.statusCode)) {
    response.end()
  } else {
    const content = reqConfig.response_body || uuid
    response.end(content)
  }

  // logging
  if (reqConfig.dump) logResponse(response, interimResponses, srvReqNum)
}

// what we sent, for traces; the body is only included when it isn't the test's UUID
function describeResponse (response, reqConfig, interimResponses) {
  const description = {
    status: response.statusCode,
    headers: response.getHeaders()
  }
  const interim = interimResponses.map(([status, headers = []]) => [status, Object.fromEntries(headers)])
  if (interim.length) description.interim = interim
  if (reqConfig.disconnect) {
    description.disconnect = true
  } else if (reqConfig.response_body && !noBodyStatus.has(response.statusCode)) {
    description.body = reqConfig.response_body
  }
  return description
}
return { handleTest }
})()

const { handleTest } = modules['test-engine/server/handle-test.mjs']
const { setConfig, stash } = modules['test-engine/server/utils.mjs']
globalThis.cacheTestServer = { handleTest, setConfig, stash }
