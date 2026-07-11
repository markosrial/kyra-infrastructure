# Kyra Elasticsearch Access Setup

This document describes the Kyra access model for Elasticsearch and Kibana.

The setup has one technical Elasticsearch user, **kyra_catalog**, and two custom roles:

| Item | Purpose |
|---|---|
| **kyra_catalog** | Technical user used by the Kyra service to access Elasticsearch indices. |
| **kyra_system** | Shared index-access role. It grants the Kyra service the permissions it needs across the Kyra indices. |
| **kyra_admin** | Kibana role that grants read-only access to the metrics dashboard. It is configured in the Kibana interface. |

> **Important**
>
> **kyra_system** is a custom Kyra role, not Elasticsearch's built-in **kibana_system** role. Do not assign **kibana_system** to application users; it is reserved for the Kibana server's internal communication with Elasticsearch.

---

# 1. Create the shared kyra_system role

Only one role is used for Kyra's index access. Add every Kyra index that the service must use to the names list. The examples below use the current application indices:

- **catalog**
- **trackers**
- **book_trackers_extended**

Run the following request in **Kibana > Dev Tools > Console** with an account that has the **manage_security** privilege:

~~~http
PUT /_security/role/kyra_system
{
  "cluster": [],
  "indices": [
    {
      "names": [
        "catalog",
        "trackers",
        "book_trackers_extended"
      ],
      "privileges": [
        "create_index",
        "read",
        "index",
        "view_index_metadata"
      ]
    }
  ],
  "applications": [],
  "run_as": [],
  "metadata": {
    "description": "Shared Elasticsearch index access for the Kyra service"
  }
}
~~~

This role allows the service to create the listed indices, read documents, and insert or update documents.

> **Note**
>
> If indices are always created during the infrastructure deployment, remove **create_index**. If the service only creates new documents and must never update an existing document, replace **index** with **create_doc**.

The role request creates the role if it does not exist and replaces its entire definition if it already exists. Always include every required index and privilege when updating it.

---

# 2. Create the kyra_catalog technical user

Create the Elasticsearch user and assign the shared kyra_system role. The same request can be sent from Kibana Dev Tools or with curl.

~~~bash
curl --fail --silent --show-error \
  -u "elastic:$ELASTIC_PASSWORD" \
  -X PUT "http://localhost:9200/_security/user/kyra_catalog" \
  -H "Content-Type: application/json" \
  -d '{
    "password": "REPLACE_WITH_A_SECURE_SECRET",
    "roles": ["kyra_system"],
    "full_name": "Kyra Catalog Service",
    "enabled": true
  }'
~~~

Store **ELASTIC_PASSWORD** and the **kyra_catalog** password in a secret manager or secure environment variables. Do not commit real credentials to the repository.

## Verify the user and role

~~~http
GET /_security/user/kyra_catalog
~~~

~~~http
GET /_security/role/kyra_system
~~~

---

# 3. kyra_admin: read-only metrics dashboard access

**kyra_admin** is a Kibana role for people who need to view the metrics dashboard. It is not required by the **kyra_catalog** service user unless that technical account must also sign in to the Kibana interface.

Configure this role through the Kibana interface:

1. Open **Stack Management > Roles**.
2. Create or open the **kyra_admin** role.
3. Add the required index privileges as **Read** and **View index metadata** for the metrics index, for example **book_trackers_extended**.
4. In the **Kibana privileges** section, select the space containing the metrics dashboard.
5. Grant **Read** access to **Dashboard** and any other feature required to display it, such as **Discover**.
6. Save the role.

Assign **kyra_admin** only to the Kibana users who need dashboard access. Kibana roles and Elasticsearch index privileges are cumulative: a user with both **kyra_system** and **kyra_admin** receives the combined permissions of both roles.

> **Least-privilege recommendation**
>
> Keep **kyra_catalog** limited to **kyra_system** when it is used only by the backend service. Use separate named Kibana users with **kyra_admin** for people viewing metrics.

---

# 4. Create an index as the service

Use the **kyra_catalog** credentials to create a permitted index. This also verifies that the **kyra_system** role is correctly assigned:

~~~bash
curl --fail --silent --show-error \
  -u "kyra_catalog:$KYRA_CATALOG_PASSWORD" \
  -X PUT "http://localhost:9200/kyra_catalog" \
  -H "Content-Type: application/json" \
  -d '{
    "mappings": {
      "dynamic": true
    }
  }'
~~~

If the index already exists, Elasticsearch returns **resource_already_exists_exception**. For repeatable deployments, create the index during the infrastructure phase and remove **create_index** from **kyra_system**.

---

# 5. Remove or disable access

Disable the technical user when access may need to be restored later:

~~~http
PUT /_security/user/kyra_catalog/_disable
~~~

Permanently delete the user:

~~~http
DELETE /_security/user/kyra_catalog
~~~

Before deleting the shared role, first remove it from every user that has it assigned:

~~~http
DELETE /_security/role/kyra_system
~~~
