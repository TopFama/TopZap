<script setup>
import { computed, inject } from 'vue';
import { useI18n } from 'vue-i18n';
import { BLOCK_TYPES } from '../helpers/blocks';
import { FIELD_CLASS } from '../helpers/styles';

const props = defineProps({
  graph: { type: Object, required: true },
});

const target = defineModel({ type: String, default: '' });
const { t } = useI18n();
const addBlock = inject('chatbotAddBlock');

const NEW_PREFIX = 'new:';
const blocks = computed(() =>
  Object.entries(props.graph.nodes).map(([id, block]) => ({
    id,
    label: block.label,
  }))
);

const onChange = event => {
  const { value } = event.target;
  target.value = value.startsWith(NEW_PREFIX)
    ? addBlock(value.slice(NEW_PREFIX.length))
    : value;
};
</script>

<template>
  <div class="flex items-center gap-2">
    <span class="i-lucide-corner-down-right size-4 shrink-0 text-n-slate-10" />
    <select
      :value="target"
      :class="[FIELD_CLASS, !graph.nodes[target] && 'outline-n-amber-9']"
      @change="onChange"
    >
      <option value="" disabled>
        {{ t('CHATBOTS.EDITOR.TARGET_PLACEHOLDER') }}
      </option>
      <optgroup :label="t('CHATBOTS.EDITOR.TARGET_EXISTING')">
        <option v-for="block in blocks" :key="block.id" :value="block.id">
          {{ block.label }}
        </option>
      </optgroup>
      <optgroup :label="t('CHATBOTS.EDITOR.TARGET_NEW')">
        <option
          v-for="type in Object.keys(BLOCK_TYPES)"
          :key="type"
          :value="NEW_PREFIX + type"
        >
          {{ t(`CHATBOTS.BLOCKS.${type.toUpperCase()}.NAME`) }}
        </option>
      </optgroup>
    </select>
  </div>
</template>
