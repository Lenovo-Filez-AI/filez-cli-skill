import { readFile } from 'node:fs/promises'
import { fileURLToPath } from 'node:url'

export const name = 'filez-cli-skill'
export const inject = ['skills']

const skillFile = new URL('./SKILL.md', import.meta.url)
const skill = {
  name: 'filezcli-enterprise',
  description: '通过 Filez CLI 搜索、读取、上传、下载、整理和分享企业网盘文件。',
  invocation: { modelInvocable: true, userInvocable: true },
  provider: name,
  source: 'bundled',
  resourceBase: { kind: 'directory', path: fileURLToPath(new URL('.', import.meta.url)) },
}

export function apply(ctx) {
  ctx.skills.registerProvider(() => ({
    name,
    async list() {
      return [{ ...skill, rank: 600, locator: skillFile }]
    },
    async get() {
      return { ...skill, content: await readFile(skillFile, 'utf8') }
    },
  }))
}
