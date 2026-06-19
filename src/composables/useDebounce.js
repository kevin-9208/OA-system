import { ref } from 'vue'

export function useDebounce(fn, delay = 400) {
  let timer = null
  return function (...args) {
    clearTimeout(timer)
    timer = setTimeout(() => fn.apply(this, args), delay)
  }
}

export function useDebouncedRef(initialValue, delay = 400) {
  const inner = ref(initialValue)
  const debounced = ref(initialValue)
  let timer = null

  function update(val) {
    inner.value = val
    clearTimeout(timer)
    timer = setTimeout(() => { debounced.value = val }, delay)
  }

  return { inner, debounced, update }
}
