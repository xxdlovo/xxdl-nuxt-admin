import test from 'node:test'
import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { AppError } from '../server/utils/appError'
import { resolveAppErrorMessage } from '../server/utils/appErrorMessage'
import {
    createMessageTranslator,
    deepMergeMessages,
    interpolate,
    resolveNestedKey,
    type MessageTree
} from '../server/utils/serverI18nDictionary'

const coreZh = JSON.parse(readFileSync(new URL('../app/locales/zh.json', import.meta.url), 'utf8')) as MessageTree
const coreEn = JSON.parse(readFileSync(new URL('../app/locales/en.json', import.meta.url), 'utf8')) as MessageTree

const hostZh = {
    rpa: {
        hourlyLimitExceeded: '当前小时的查询次数已达上限（{count} 次），请稍后再试',
        rateLimited: '操作过于频繁，请等待 {seconds} 秒后再试'
    },
    system: {
        // 只覆盖一个 key，不能把基座 system 下的其它文案一起覆盖掉
        demoReadonly: '宿主：演示环境已关闭写操作'
    }
}

const hostEn = {
    rpa: {
        hourlyLimitExceeded: 'Hourly query limit reached ({count} times). Please try again later.',
        rateLimited: 'Too many requests. Please wait {seconds} seconds.'
    }
}

test('deepMergeMessages merges nested dictionaries and keeps base siblings', () => {
    const merged = deepMergeMessages(coreZh, hostZh)

    assert.equal(resolveNestedKey(merged, 'rpa.hourlyLimitExceeded'), hostZh.rpa.hourlyLimitExceeded)
    assert.equal(resolveNestedKey(merged, 'system.demoReadonly'), hostZh.system.demoReadonly)
    assert.equal(resolveNestedKey(merged, 'system.businessError'), resolveNestedKey(coreZh, 'system.businessError'))
    assert.equal(resolveNestedKey(merged, 'common.notExist'), resolveNestedKey(coreZh, 'common.notExist'))
    // 原对象不被修改
    assert.equal((coreZh.system as Record<string, unknown>).demoReadonly, '演示环境不允许操作')
})

test('deepMergeMessages replaces arrays/null leaves and skips prototype keys', () => {
    const base = { a: { list: [1, 2], value: 'base', keep: 'yes' }, b: 'base' }
    const override = { a: { list: [3], value: null }, b: { nested: true } }
    const merged = deepMergeMessages(base, override)

    assert.deepEqual(merged, { a: { list: [3], value: null, keep: 'yes' }, b: { nested: true } })

    const polluted = deepMergeMessages({}, JSON.parse('{"__proto__":{"polluted":true},"constructor":{"x":1},"safe":1}'))
    assert.equal(({} as Record<string, unknown>).polluted, undefined)
    assert.equal(Object.prototype.hasOwnProperty.call(polluted, '__proto__'), false)
    assert.deepEqual(polluted, { safe: 1 })
})

test('translator resolves layer dictionaries in zh/en and keeps missing keys intact', () => {
    const zh = createMessageTranslator(deepMergeMessages(coreZh, hostZh))
    const en = createMessageTranslator(deepMergeMessages(coreEn, hostEn))

    assert.equal(zh('rpa.hourlyLimitExceeded', { count: 10 }), '当前小时的查询次数已达上限（10 次），请稍后再试')
    assert.equal(en('rpa.hourlyLimitExceeded', { count: 10 }), 'Hourly query limit reached (10 times). Please try again later.')
    assert.equal(zh('rpa.rateLimited', { seconds: 30 }), '操作过于频繁，请等待 30 秒后再试')
    assert.equal(zh('rpa.notExists'), 'rpa.notExists')
    assert.equal(zh('system.demoReadonly'), '宿主：演示环境已关闭写操作')
    assert.equal(zh('common.notExist'), '查询数据不存在')
    assert.equal(en('common.notExist'), 'Query data does not exist')
    assert.equal(interpolate('值 {value} 保留 {other}', { value: 1 }), '值 1 保留 {other}')
})

test('resolveAppErrorMessage translates host key and preserves i18nKey/type', () => {
    const zh = createMessageTranslator(deepMergeMessages(coreZh, hostZh))
    const en = createMessageTranslator(deepMergeMessages(coreEn, hostEn))

    const zhResult = resolveAppErrorMessage(
        new AppError('rpa.hourlyLimitExceeded', { params: { count: 10 } }),
        zh
    )
    assert.deepEqual(zhResult, {
        i18nKey: 'rpa.hourlyLimitExceeded',
        errorType: '业务错误',
        message: '当前小时的查询次数已达上限（10 次），请稍后再试'
    })

    const enResult = resolveAppErrorMessage(
        new AppError('rpa.hourlyLimitExceeded', { params: { count: 10 } }),
        en
    )
    assert.deepEqual(enResult, {
        i18nKey: 'rpa.hourlyLimitExceeded',
        errorType: 'Business error',
        message: 'Hourly query limit reached (10 times). Please try again later.'
    })
})

test('resolveAppErrorMessage falls back to original message then generic business error', () => {
    const zh = createMessageTranslator(deepMergeMessages(coreZh, hostZh))

    const withMessage = resolveAppErrorMessage(
        new AppError('rpa.unknownKey', { message: '当前小时的查询次数已达上限（N 次），请稍后再试' }),
        zh
    )
    assert.equal(withMessage.message, '当前小时的查询次数已达上限（N 次），请稍后再试')
    assert.equal(withMessage.errorType, '业务错误')

    const withoutMessage = resolveAppErrorMessage(new AppError('rpa.unknownKey'), zh)
    assert.equal(withoutMessage.message, '业务错误')
    assert.equal(withoutMessage.errorType, '业务错误')
})

test('resolveAppErrorMessage keeps {message} interpolation and base keys working', () => {
    const zh = createMessageTranslator(coreZh)
    const en = createMessageTranslator(coreEn)

    const lockedZh = resolveAppErrorMessage(new AppError('auth.accountLocked', { message: '10' }), zh)
    assert.equal(lockedZh.message, '账号已锁定，请 10 分钟后再试')

    const lockedEn = resolveAppErrorMessage(new AppError('auth.accountLocked', { message: '10' }), en)
    assert.equal(lockedEn.message, 'Account locked. Please try again in 10 minute(s)')

    const demo = resolveAppErrorMessage(new AppError('system.demoReadonly'), zh)
    assert.equal(demo.message, '演示环境不允许操作')
    assert.equal(demo.errorType, '业务错误')

    const notExist = resolveAppErrorMessage(new AppError('common.notExist'), en)
    assert.equal(notExist.message, 'Query data does not exist')
})

test('structured params override legacy message param without mutating inputs', () => {
    const zh = createMessageTranslator(deepMergeMessages(coreZh, {
        rpa: { custom: '参数 {message} / {count}' }
    }))
    const params = { count: 5, message: '显式覆盖' }
    const result = resolveAppErrorMessage(
        new AppError('rpa.custom', { message: '原始文案', params }),
        zh
    )

    assert.equal(result.message, '参数 显式覆盖 / 5')
    assert.deepEqual(params, { count: 5, message: '显式覆盖' })
})
