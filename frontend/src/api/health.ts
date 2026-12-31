import type { components } from './generated/schema'

export type HealthResponse = components['schemas']['HealthResponse']

export async function fetchHealth(baseUrl = ''): Promise<HealthResponse> {
  const response = await fetch(`${baseUrl}/api/health`)
  if (!response.ok) {
    throw new Error(`Health request failed with status ${response.status}`)
  }
  return (await response.json()) as HealthResponse
}
