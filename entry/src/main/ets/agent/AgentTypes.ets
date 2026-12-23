import { ItemType, LostItem, MatchResult } from '../model/LostItem'

export type AgentSource = 'llm' | 'local'
export type MissingField = 'category' | 'location'

export interface AgentIntent {
  type: ItemType
  category: string
  color: string
  location: string
  time: string
  description: string
  imageSummary: string
  visionUsed: boolean
  source: AgentSource
}

export interface ToolFunctionCall {
  name: string
  arguments: string
}

export interface ToolCall {
  id: string
  type: string
  function: ToolFunctionCall
}

export interface ImageUrl {
  url: string
  detail?: string
}

export interface ContentPart {
  type: string
  text?: string
  image_url?: ImageUrl
}

export type MessageContent = string | ContentPart[]

export interface ChatMessage {
  role: string
  content?: MessageContent
  reasoning_content?: string
  tool_calls?: ToolCall[]
  tool_call_id?: string
}

export interface JsonSchemaProperties {
  category?: JsonSchema
  color?: JsonSchema
  location?: JsonSchema
  keyword?: JsonSchema
  matches?: JsonSchema
  summary?: JsonSchema
  id?: JsonSchema
  reason?: JsonSchema
}

export interface JsonSchema {
  type: string
  description?: string
  properties?: JsonSchemaProperties
  items?: JsonSchema
  required?: string[]
}

export interface ToolDefinition {
  name: string
  description: string
  parameters: JsonSchema
}

export interface ToolDef {
  type: string
  function: ToolDefinition
}

export interface AgentOutcome {
  status: 'done' | 'need_info'
  field?: MissingField
  question?: string
  item?: LostItem
  results?: MatchResult[]
  summary?: string
  steps?: string[]
  source?: AgentSource
}
