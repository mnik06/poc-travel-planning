class KnowledgeGraphService {
  getKnowledgeGraph () {
    return $fetch('/api/knowledge-graph')
  }
}

export const knowledgeGraphService = new KnowledgeGraphService()
