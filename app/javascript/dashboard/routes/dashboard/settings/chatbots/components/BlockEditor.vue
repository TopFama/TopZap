<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import { useMapGetter } from 'dashboard/composables/store';
import {
  BLOCK_TYPES,
  VALIDATIONS,
  OPERATORS,
  MAX_MENU_OPTIONS,
  MAX_OPTION_LABEL,
  graphVariables,
} from '../helpers/blocks';
import { FIELD_CLASS, LABEL_CLASS, HELP_CLASS } from '../helpers/styles';

import Button from 'dashboard/components-next/button/Button.vue';
import Switch from 'dashboard/components-next/switch/Switch.vue';
import TargetPicker from './TargetPicker.vue';
import DatabaseQueryFields from './DatabaseQueryFields.vue';

const props = defineProps({
  graph: { type: Object, required: true },
  blockId: { type: String, required: true },
  tables: { type: Array, default: () => [] },
  credentials: { type: Array, default: () => [] },
  nativeMenu: { type: Boolean, default: false },
  problems: { type: Array, default: () => [] },
});
const emit = defineEmits(['setStart', 'remove', 'close']);

const block = defineModel('block', { type: Object, required: true });

const { t } = useI18n();
const teams = useMapGetter('teams/getTeams');
const agents = useMapGetter('agents/getAgents');
const labels = useMapGetter('labels/getLabels');

const meta = computed(() => BLOCK_TYPES[block.value.type]);
const typeKey = computed(() => block.value.type.toUpperCase());
const variables = computed(() => graphVariables(props.graph));
const table = computed(() =>
  props.tables.find(item => item.id === Number(block.value.table_id))
);
const tableColumns = computed(() => table.value?.columns || []);
const hasText = computed(
  () => 'text' in block.value && block.value.type !== 'db_query'
);
const hasErrorExit = computed(() =>
  ['webhook', 'db_query'].includes(block.value.type)
);
const hasBack = computed(() => 'back' in block.value);
const hasNext = computed(() => 'next' in block.value);

const insertVariable = name => {
  block.value.text = `${block.value.text || ''}{{${name}}}`;
};

const toggleLink = () => {
  if (block.value.link) delete block.value.link;
  else block.value.link = { label: '', url: 'https://' };
};
const toggleContact = () => {
  if (block.value.contact) delete block.value.contact;
  else block.value.contact = { name: '', phone: '' };
};
const toggleInList = (list, value) => {
  const index = list.indexOf(value);
  if (index >= 0) list.splice(index, 1);
  else list.push(value);
};
</script>

<template>
  <div class="flex flex-col h-full">
    <div
      class="flex items-center justify-between gap-2 px-4 py-3 border-b border-n-weak"
    >
      <span
        class="flex items-center gap-1.5 px-2 py-1 text-xs font-medium rounded-md"
        :class="meta.tone"
      >
        <span class="size-4" :class="meta.icon" />
        {{ t(`CHATBOTS.BLOCKS.${typeKey}.NAME`) }}
      </span>
      <Button
        size="xs"
        variant="ghost"
        color="slate"
        icon="i-lucide-x"
        @click="emit('close')"
      />
    </div>

    <div class="flex flex-col flex-1 gap-5 p-4 overflow-y-auto">
      <p class="mb-0" :class="HELP_CLASS">
        {{ t(`CHATBOTS.BLOCKS.${typeKey}.HELP`) }}
      </p>

      <ul
        v-if="problems.length"
        class="flex flex-col gap-1 p-3 mb-0 list-none rounded-lg bg-n-amber-2"
      >
        <li
          v-for="problem in problems"
          :key="problem"
          class="flex items-start gap-2 text-xs text-n-amber-11"
        >
          <span class="i-lucide-triangle-alert size-3.5 mt-0.5 shrink-0" />
          {{ problem }}
        </li>
      </ul>

      <label class="flex flex-col gap-1.5">
        <span :class="LABEL_CLASS">{{ t('CHATBOTS.FIELDS.BLOCK_NAME') }}</span>
        <input v-model="block.label" :class="FIELD_CLASS" />
      </label>

      <label v-if="block.type === 'webhook'" class="flex flex-col gap-1.5">
        <span :class="LABEL_CLASS">{{ t('CHATBOTS.FIELDS.WEBHOOK_URL') }}</span>
        <input
          v-model="block.url"
          :class="FIELD_CLASS"
          :placeholder="t('CHATBOTS.FIELDS.URL_PLACEHOLDER')"
        />
        <span :class="HELP_CLASS">{{ t('CHATBOTS.FIELDS.WEBHOOK_HELP') }}</span>
      </label>

      <DatabaseQueryFields
        v-if="block.type === 'db_query'"
        v-model:block="block"
        :credentials="credentials"
        :variables="variables"
      />

      <div v-if="hasText" class="flex flex-col gap-1.5">
        <span :class="LABEL_CLASS">
          {{ t(`CHATBOTS.BLOCKS.${typeKey}.TEXT_LABEL`) }}
        </span>
        <textarea
          v-model="block.text"
          rows="5"
          class="!h-auto"
          :class="[FIELD_CLASS]"
        />
        <div class="flex flex-wrap items-center gap-1">
          <span :class="HELP_CLASS">{{ t('CHATBOTS.FIELDS.INSERT') }}</span>
          <button
            v-for="name in variables"
            :key="name"
            type="button"
            class="px-1.5 py-0.5 text-xs rounded-md bg-n-alpha-2 text-n-slate-12 hover:bg-n-alpha-3"
            @click="insertVariable(name)"
          >
            {{
              name === 'contact.name' ? t('CHATBOTS.FIELDS.CONTACT_NAME') : name
            }}
          </button>
        </div>
      </div>

      <!-- Mensagem: link e contato -->
      <template v-if="block.type === 'message'">
        <div class="flex flex-col gap-2 p-3 rounded-lg border border-n-weak">
          <div class="flex items-center justify-between">
            <span :class="LABEL_CLASS">{{ t('CHATBOTS.FIELDS.LINK') }}</span>
            <Switch :model-value="!!block.link" @change="toggleLink" />
          </div>
          <template v-if="block.link">
            <input
              v-model="block.link.label"
              :class="FIELD_CLASS"
              :placeholder="t('CHATBOTS.FIELDS.LINK_LABEL')"
            />
            <input
              v-model="block.link.url"
              :class="FIELD_CLASS"
              :placeholder="t('CHATBOTS.FIELDS.URL_PLACEHOLDER')"
            />
          </template>
        </div>
        <div class="flex flex-col gap-2 p-3 rounded-lg border border-n-weak">
          <div class="flex items-center justify-between">
            <span :class="LABEL_CLASS">{{ t('CHATBOTS.FIELDS.CONTACT') }}</span>
            <Switch :model-value="!!block.contact" @change="toggleContact" />
          </div>
          <template v-if="block.contact">
            <input
              v-model="block.contact.name"
              :class="FIELD_CLASS"
              :placeholder="t('CHATBOTS.FIELDS.CONTACT_CARD_NAME')"
            />
            <input
              v-model="block.contact.phone"
              :class="FIELD_CLASS"
              :placeholder="t('CHATBOTS.FIELDS.CONTACT_CARD_PHONE')"
            />
          </template>
        </div>
      </template>

      <!-- Menu: opções -->
      <div v-if="block.type === 'menu'" class="flex flex-col gap-2">
        <span :class="LABEL_CLASS">{{ t('CHATBOTS.FIELDS.OPTIONS') }}</span>
        <span :class="HELP_CLASS">
          {{
            nativeMenu
              ? t('CHATBOTS.FIELDS.OPTIONS_HELP_NATIVE')
              : t('CHATBOTS.FIELDS.OPTIONS_HELP_TEXT')
          }}
        </span>
        <div
          v-for="(option, index) in block.options"
          :key="index"
          class="flex flex-col gap-2 p-3 rounded-lg border border-n-weak"
        >
          <div class="flex items-center gap-2">
            <span
              class="flex items-center justify-center text-xs font-medium rounded-md size-6 shrink-0 bg-n-alpha-2 text-n-slate-12"
            >
              {{ index + 1 }}
            </span>
            <input
              v-model="option.label"
              :maxlength="MAX_OPTION_LABEL"
              :class="FIELD_CLASS"
              :placeholder="t('CHATBOTS.FIELDS.OPTION_PLACEHOLDER')"
            />
            <Button
              size="xs"
              variant="ghost"
              color="ruby"
              icon="i-lucide-trash-2"
              @click="block.options.splice(index, 1)"
            />
          </div>
          <TargetPicker v-model="option.next" :graph="graph" />
        </div>
        <div>
          <Button
            size="sm"
            variant="faded"
            color="slate"
            icon="i-lucide-plus"
            :disabled="block.options.length >= MAX_MENU_OPTIONS"
            :label="t('CHATBOTS.FIELDS.ADD_OPTION')"
            @click="block.options.push({ label: '', next: '' })"
          />
        </div>
      </div>

      <!-- Pergunta -->
      <template v-if="block.type === 'question'">
        <label class="flex flex-col gap-1.5">
          <span :class="LABEL_CLASS">{{
            t('CHATBOTS.FIELDS.VALIDATION')
          }}</span>
          <select v-model="block.validation" :class="FIELD_CLASS">
            <option v-for="item in VALIDATIONS" :key="item" :value="item">
              {{ t(`CHATBOTS.VALIDATIONS.${item.toUpperCase()}`) }}
            </option>
          </select>
        </label>
        <label class="flex flex-col gap-1.5">
          <span :class="LABEL_CLASS">{{
            t('CHATBOTS.FIELDS.INVALID_TEXT')
          }}</span>
          <textarea
            v-model="block.invalid_text"
            rows="3"
            class="!h-auto"
            :class="[FIELD_CLASS]"
          />
        </label>
      </template>

      <!-- Tabelas -->
      <template v-if="['table_menu', 'table_search'].includes(block.type)">
        <label class="flex flex-col gap-1.5">
          <span :class="LABEL_CLASS">{{ t('CHATBOTS.FIELDS.TABLE') }}</span>
          <select v-model="block.table_id" :class="FIELD_CLASS">
            <option v-for="item in tables" :key="item.id" :value="item.id">
              {{ item.name }}
            </option>
          </select>
        </label>
        <label v-if="block.type === 'table_menu'" class="flex flex-col gap-1.5">
          <span :class="LABEL_CLASS">{{ t('CHATBOTS.FIELDS.COLUMN') }}</span>
          <select v-model="block.column" :class="FIELD_CLASS">
            <option
              v-for="column in tableColumns"
              :key="column"
              :value="column"
            >
              {{ column }}
            </option>
          </select>
        </label>
        <div class="flex flex-col gap-1.5">
          <span :class="LABEL_CLASS">{{ t('CHATBOTS.FIELDS.FILTER') }}</span>
          <div class="flex items-center gap-2">
            <select v-model="block.filter_column" :class="FIELD_CLASS">
              <option value="">{{ t('CHATBOTS.FIELDS.NO_FILTER') }}</option>
              <option
                v-for="column in tableColumns"
                :key="column"
                :value="column"
              >
                {{ column }}
              </option>
            </select>
            <span class="text-sm text-n-slate-11">=</span>
            <select v-model="block.filter_variable" :class="FIELD_CLASS">
              <option value="" />
              <option v-for="name in variables" :key="name" :value="name">
                {{ name }}
              </option>
            </select>
          </div>
        </div>
        <template v-if="block.type === 'table_search'">
          <div class="flex flex-col gap-1.5">
            <span :class="LABEL_CLASS">{{
              t('CHATBOTS.FIELDS.SEARCH_COLUMNS')
            }}</span>
            <div class="flex flex-wrap gap-1.5">
              <button
                v-for="column in tableColumns"
                :key="column"
                type="button"
                class="px-2 py-1 text-xs rounded-md"
                :class="
                  block.search_columns.includes(column)
                    ? 'bg-n-brand text-white'
                    : 'bg-n-alpha-2 text-n-slate-12'
                "
                @click="toggleInList(block.search_columns, column)"
              >
                {{ column }}
              </button>
            </div>
          </div>
          <label class="flex flex-col gap-1.5">
            <span :class="LABEL_CLASS">{{
              t('CHATBOTS.FIELDS.LIST_TEMPLATE')
            }}</span>
            <input v-model="block.list_template" :class="FIELD_CLASS" />
            <span :class="HELP_CLASS">{{
              t('CHATBOTS.FIELDS.LIST_TEMPLATE_HELP')
            }}</span>
          </label>
          <label class="flex flex-col gap-1.5">
            <span :class="LABEL_CLASS">{{
              t('CHATBOTS.FIELDS.NOT_FOUND_TEXT')
            }}</span>
            <textarea
              v-model="block.not_found_text"
              rows="3"
              class="!h-auto"
              :class="[FIELD_CLASS]"
            />
          </label>
        </template>
      </template>

      <label v-if="'variable' in block" class="flex flex-col gap-1.5">
        <span :class="LABEL_CLASS">{{ t('CHATBOTS.FIELDS.VARIABLE') }}</span>
        <input
          v-model="block.variable"
          :class="FIELD_CLASS"
          :placeholder="t('CHATBOTS.FIELDS.VARIABLE_PLACEHOLDER')"
        />
        <span :class="HELP_CLASS">{{
          t('CHATBOTS.FIELDS.VARIABLE_HELP')
        }}</span>
      </label>

      <!-- Condição -->
      <div v-if="block.type === 'condition'" class="flex flex-col gap-2">
        <span :class="LABEL_CLASS">{{ t('CHATBOTS.FIELDS.RULES') }}</span>
        <div
          v-for="(rule, index) in block.rules"
          :key="index"
          class="flex flex-col gap-2 p-3 rounded-lg border border-n-weak"
        >
          <div class="flex items-center gap-2">
            <select v-model="rule.variable" :class="FIELD_CLASS">
              <option v-for="name in variables" :key="name" :value="name">
                {{ name }}
              </option>
            </select>
            <Button
              size="xs"
              variant="ghost"
              color="ruby"
              icon="i-lucide-trash-2"
              @click="block.rules.splice(index, 1)"
            />
          </div>
          <select v-model="rule.operator" :class="FIELD_CLASS">
            <option v-for="item in OPERATORS" :key="item" :value="item">
              {{ t(`CHATBOTS.OPERATORS.${item.toUpperCase()}`) }}
            </option>
          </select>
          <input
            v-if="!['present', 'blank'].includes(rule.operator)"
            v-model="rule.value"
            :class="FIELD_CLASS"
          />
          <TargetPicker v-model="rule.next" :graph="graph" />
        </div>
        <div>
          <Button
            size="sm"
            variant="faded"
            color="slate"
            icon="i-lucide-plus"
            :label="t('CHATBOTS.FIELDS.ADD_RULE')"
            @click="
              block.rules.push({
                variable: '',
                operator: 'equals',
                value: '',
                next: '',
              })
            "
          />
        </div>
        <span :class="LABEL_CLASS">{{ t('CHATBOTS.FIELDS.ELSE') }}</span>
        <TargetPicker v-model="block.else_next" :graph="graph" />
      </div>

      <!-- Transferir -->
      <template v-if="block.type === 'handoff'">
        <label class="flex flex-col gap-1.5">
          <span :class="LABEL_CLASS">{{ t('CHATBOTS.FIELDS.TEAM') }}</span>
          <select v-model="block.team_id" :class="FIELD_CLASS">
            <option value="">{{ t('CHATBOTS.FIELDS.ANY_TEAM') }}</option>
            <option v-for="team in teams" :key="team.id" :value="team.id">
              {{ team.name }}
            </option>
          </select>
        </label>
        <label class="flex flex-col gap-1.5">
          <span :class="LABEL_CLASS">{{ t('CHATBOTS.FIELDS.AGENT') }}</span>
          <select v-model="block.assignee_id" :class="FIELD_CLASS">
            <option value="">{{ t('CHATBOTS.FIELDS.ANY_AGENT') }}</option>
            <option v-for="agent in agents" :key="agent.id" :value="agent.id">
              {{ agent.name }}
            </option>
          </select>
          <span :class="HELP_CLASS">{{ t('CHATBOTS.FIELDS.AGENT_HELP') }}</span>
        </label>
        <div v-if="labels.length" class="flex flex-col gap-1.5">
          <span :class="LABEL_CLASS">{{ t('CHATBOTS.FIELDS.LABELS') }}</span>
          <div class="flex flex-wrap gap-1.5">
            <button
              v-for="label in labels"
              :key="label.id"
              type="button"
              class="px-2 py-1 text-xs rounded-md"
              :class="
                block.labels.includes(label.title)
                  ? 'bg-n-brand text-white'
                  : 'bg-n-alpha-2 text-n-slate-12'
              "
              @click="toggleInList(block.labels, label.title)"
            >
              {{ label.title }}
            </button>
          </div>
        </div>
        <p
          class="flex items-start gap-2 p-3 mb-0 text-xs rounded-lg bg-n-blue-2 text-n-blue-11"
        >
          <span class="i-lucide-bell-ring size-4 shrink-0" />
          {{ t('CHATBOTS.FIELDS.HANDOFF_PUSH') }}
        </p>
      </template>

      <div v-if="hasBack" class="flex items-center justify-between gap-3">
        <div class="flex flex-col">
          <span :class="LABEL_CLASS">{{ t('CHATBOTS.FIELDS.BACK') }}</span>
          <span :class="HELP_CLASS">{{ t('CHATBOTS.FIELDS.BACK_HELP') }}</span>
        </div>
        <Switch v-model="block.back" />
      </div>

      <div v-if="hasNext" class="flex flex-col gap-1.5">
        <span :class="LABEL_CLASS">
          {{
            hasErrorExit
              ? t('CHATBOTS.FIELDS.NEXT_SUCCESS')
              : t('CHATBOTS.FIELDS.NEXT')
          }}
        </span>
        <TargetPicker v-model="block.next" :graph="graph" />
      </div>
      <div v-if="hasErrorExit" class="flex flex-col gap-1.5">
        <span :class="LABEL_CLASS">{{ t('CHATBOTS.FIELDS.NEXT_ERROR') }}</span>
        <TargetPicker v-model="block.error_next" :graph="graph" />
      </div>
    </div>

    <div
      class="flex items-center justify-between gap-2 px-4 py-3 border-t border-n-weak"
    >
      <Button
        size="sm"
        variant="faded"
        color="slate"
        icon="i-lucide-play"
        :disabled="graph.start === blockId"
        :label="t('CHATBOTS.EDITOR.SET_START')"
        @click="emit('setStart')"
      />
      <Button
        size="sm"
        variant="ghost"
        color="ruby"
        icon="i-lucide-trash-2"
        :disabled="graph.start === blockId"
        :label="t('CHATBOTS.EDITOR.DELETE_BLOCK')"
        @click="emit('remove')"
      />
    </div>
  </div>
</template>
