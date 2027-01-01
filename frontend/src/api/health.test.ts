import { HttpResponse, http } from 'msw'
import { setupServer } from 'msw/node'
import { afterAll, afterEach, beforeAll, describe, expect, it } from 'vitest'
import { fetchHealth, type HealthResponse } from './health'

const server = setupServer()

beforeAll(() => server.listen({ onUnhandledFrame: 'error' }))
afterEach(() => server.resetHandlers())
afterAll(() => server.close())

describe('fetchHealth', () => {
  it('returns the health response defined by the OpenAPI contract', async () => {
    const body: HealthResponse = { status: 'UP' }
    server.use(http.get('http://api.test/api/health', () => HttpResponse.json(body)))

    await expect(fetchHealth('http://api.test')).resolves.toEqual({ status: 'UP' })
  })

  it('fails on a non-success status', async () => {
    server.use(
      http.get('http://api.test/api/health', () => new HttpResponse(null, { status: 500 })),
    )

    await expect(fetchHealth('http://api.test')).rejects.toThrow('status 500')
  })
})
