<script lang="ts" setup>
const { tripId } = useRoute('trips-tripId').params

// Placeholder: once the trip loads, planning → conversation, ready/failed → plan
await navigateTo({ name: 'trips-tripId-conversation', params: { tripId } }, { replace: true })
</script>
