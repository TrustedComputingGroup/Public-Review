# Certificate Generation Scripts

## Purpose

This directory contains the scripts used to generate and validate all example certificates included in the repository. The generated artifacts are written to the [examples](../examples) directory and consist of certificate chains, Endorsement Key (EK) Certificates, and Platform Certificates.

NOTE: These scripts are provided to document how the example certificates in this repository were generated and validated. They are not intended for general purpose certificate generation or verification.

## Prerequisites

These scripts need the following software to be installed:

* [OpenSSL](https://www.openssl.org/) 3.5 or later (see the [OpenSSL Documentation](https://docs.openssl.org/) for installation and usage)
* [PACCOR](https://github.com/nsacyber/paccor) v2.0r17 or later, installed at `/opt/paccor/bin/paccor`
  * The scripts support the `PACCOR_BIN` environment variable, which can be used to specify a custom PACCOR binary path instead of the default `/opt` location.
* [Bash](https://www.gnu.org/software/bash/) 4.0 or later
* Java Development Kit (JDK) 25
* `jq`, used to update JSON configuration files
* `curl`, used to download RFC 9500 reference EC private keys
* Network access to `https://www.rfc-editor.org/` when the RFC 9500 keys are not already present

[create_certificate_chains.sh](create_certificate_chains.sh) uses private keys to generate the example certificates. Given a local clone of this repository, users have two options regarding these keys:
* Place corresponding pre-generated private key files in a `keys/` folder under the `scripts/` directory before running the scripts, as such:
  ```
  scripts/
  ├── keys/
      ├── ecc/
  ```
* If the private key files are not provided manually, [create_certificate_chains.sh](create_certificate_chains.sh) will automatically generate and use new files as needed.

## Certificate Regeneration:

This section is intended for users who wish to modify or regenerate the example certificates included in this repository. Users who only intend to use or validate the existing certificates do not need to perform any regeneration.

NOTE: Run these scripts as a regular user and avoid using `sudo`. The scripts generate and modify files within the repository. Running them as `root` may cause generated files to be owned by `root`, which can prevent subsequent executions or normal repository operations.

### Full Certificate Regeneration (For users who do not have access to the original private key set)

The private keys used to generate the published example certificates are not distributed with this repository. As a result, users who do not possess the original private keys cannot reliably regenerate individual certificates while maintaining the validity of existing certificate chains.

**Users intending to modify or regenerate any example certificates should first run [regenerate_all_certs.sh](regenerate_all_certs.sh)** to establish a new, internally consistent set of certificates and locally generated private keys.

From the repository root, run:

```
./scripts/regenerate_all_certs.sh
```

This script:

* Deletes and regenerates all example PKI Certificate Chains, Endorsement Key (EK) Certificates, and Platform Certificates.
* Generates new private keys as needed and rebuilds the certificates in dependency order: Certificate Chains → EK Certificates → Platform Certificates.
* Ensures the regenerated certificates use a consistent set of issuer keys and certificate dependencies, allowing them to be validated together.
* **Unlike the individual certificate generation scripts, regenerates all certificates regardless of whether they already exist.**

After completing full regeneration, users can modify and regenerate individual certificates using the respective generation scripts described below. Because the necessary private keys are now available locally, individual certificates can be regenerated without rebuilding the entire certificate set, provided their issuer keys and certificate dependencies remain consistent.

**FOR USERS WHO ALREADY HAVE THE ORIGINAL PRIVATE KEY SET:** Full certificate regeneration is not necessary if users have already placed the original, corresponding private keys under `scripts/keys/` and are working with a fresh clone of the repository containing the published example certificates. In this case, individual certificates can be regenerated directly using the respective generation scripts, provided their dependencies are maintained.

### Modifying Individual Certificates (For users who already have a set of private keys placed in `scripts/keys/`)

The following instructions describe how to modify and regenerate individual certificates without rebuilding the entire certificate set, while accounting for any dependencies that may be affected by the changes. Before following these steps, users without the original private keys should complete the `Full Certificate Regeneration` process above. This ensures that subsequent individual certificate modifications can be signed using locally available private keys and validated against the corresponding certificate chains.

The general approach these instructions take to modifying individual certificates is to update the desired configuration, delete the existing certificate, and run the appropriate generation script. Since these scripts only generate certificates that are missing, this allows users to selectively regenerate certificates with their desired changes. The steps below describe this process in greater detail.

1. Modify desired fields of [ca.conf](config/ca.conf) for CA/EK certificates or the [respective configuration JSON file](config) for Platform Certificates.
2. Delete the currently existing certificate, and consider deleting any certificates that depend on it.
   * Example: If Certificate A is used by Certificate B, and A has its DN modified, B now has the incorrect DN from A and will also need to be regenerated. On the other hand, if A only had a policy modified, this would not affect contents in B, and B would not have to be regenerated.
   * Dependencies:
     * All 3 parts of certificate chain (Chain, Root, Leaf) should match each other. If one is to be regenerated, they all should be.
     * TPM CA key certs are used for EK Certificates.
     * OEM CA key certs are used for Base Platform Certificates (PCBareBones, PCUseCase1, ServerBareBones, ServerUseCase1)
     * VAR CA key certs are used for Delta Platform Certificates (PCUseCase2, ServerUseCase2).
     * EK Certificate is holder for Base Platform Certificates (PCBareBones, PCUseCase1, ServerBareBones, ServerUseCase1) encoded as X.509 Attribute Certificates.
     * Platform Certificate PCUseCase2 (Delta) references previously-issued PCUseCase1 (Base).
     * Platform Certificate ServerUseCase2 (Delta) references previously-issued ServerBareBones (Base)
3. From the repository root, run the respective certificate creation script:
   * For Certificate Chains:
     ```
     ./scripts/create_certificate_chains.sh
     ```
   * For EK Certificates:
     ```
     ./scripts/create_tpm_endorsement_certs.sh
     ```
   * For Platform Certificates:
     ```
     ./scripts/create_platform_certs.sh
     ```
4. Run the certificate verification script to ensure new certificates are valid:
   * ```
     ./scripts/check_all_certs.sh
     ```
* <details><summary>Example scenario 1: Developer intends to modify DN of TPM CA for ECC p256. DN change WOULD affect following certs in chain.</summary>

  1. Modify desired fields of [ca.conf](config/ca.conf)
  2. Delete:
    * [TCG_TPM_ecc_p256_Test_CertChain.pem](../examples/certificate_chains/tpm/ecc/chain/TCG_TPM_ecc_p256_Test_CertChain.pem)
    * [TCG_TPM_ecc_p256_TestCA_Leaf.pem](../examples/certificate_chains/tpm/ecc/leaf/TCG_TPM_ecc_p256_TestCA_Leaf.pem)
    * [TCG_TPM_ecc_p256_TestRootCA.pem](../examples/certificate_chains/tpm/ecc/root/TCG_TPM_ecc_p256_TestRootCA.pem)
    * [TCG_EK_ecc_p256_Test.pem](../examples/tpm_endorsement_certs/ecc/TCG_EK_ecc_p256_Test.pem)
    * [TCG_PlatCert_v1.1_PCBareBones_ecc_p256_Test.pem](../examples/platform_certs/v1.1/pc/attribute/ecc/TCG_PlatCert_v1.1_PCBareBones_ecc_p256_Test.pem)
    * [TCG_PlatCert_v1.1_PCUseCase1_ecc_p256_Test.pem](../examples/platform_certs/v1.1/pc/attribute/ecc/TCG_PlatCert_v1.1_PCUseCase1_ecc_p256_Test.pem)
    * [TCG_PlatCert_v1.1_PCUseCase2_ecc_p256_Test.pem](../examples/platform_certs/v1.1/pc/attribute/ecc/TCG_PlatCert_v1.1_PCUseCase2_ecc_p256_Test.pem)
    * [TCG_PlatCert_v1.1_ServerBareBones_ecc_p256_Test.pem](../examples/platform_certs/v1.1/server/attribute/ecc/TCG_PlatCert_v1.1_ServerBareBones_ecc_p256_Test.pem)
    * [TCG_PlatCert_v1.1_ServerUseCase1_ecc_p256_Test.pem](../examples/platform_certs/v1.1/server/attribute/ecc/TCG_PlatCert_v1.1_ServerUseCase1_ecc_p256_Test.pem)
    * [TCG_PlatCert_v1.1_ServerUseCase2_ecc_p256_Test.pem](../examples/platform_certs/v1.1/server/attribute/ecc/TCG_PlatCert_v1.1_ServerUseCase2_ecc_p256_Test.pem)
  3. Run:
    * [create_certificate_chains.sh](create_certificate_chains.sh)
    * [create_tpm_endorsement_certs.sh](create_tpm_endorsement_certs.sh)
    * [create_platform_certs.sh](create_platform_certs.sh)
    * [check_all_certs.sh](check_all_certs.sh)

  </details>
* <details><summary>Example scenario 2: Developer intends to add a power supply component to contents of v1.1 Platform Certificate PCUseCase1 for ECC p384. Component mod would NOT affect following certs in chain.</summary>

  1. Add power supply component to [ComponentList_PCUseCase1.json](config/platform_certs_v1.1/ComponentList_PCUseCase1.json)
  2. Delete:
    * [TCG_PlatCert_v1.1_PCUseCase1_ecc_p384_Test.pem](../examples/platform_certs/v1.1/pc/attribute/ecc/TCG_PlatCert_v1.1_PCUseCase1_ecc_p384_Test.pem)
    * [TCG_PlatCert_v1.1_PCUseCase2_ecc_p384_Test.pem](../examples/platform_certs/v1.1/pc/attribute/ecc/TCG_PlatCert_v1.1_PCUseCase2_ecc_p384_Test.pem)
  3. Run:
    * [create_platform_certs.sh](create_platform_certs.sh)
    * [check_all_certs.sh](check_all_certs.sh)

  </details>
* <details><summary>Example scenario 3: Developer intends to modify policy of OEM CA for all ECC curves. Policy change would NOT affect following certs in chain.</summary>

  1. Modify desired fields of [ca.conf](config/ca.conf)
  2. Delete:
    * [TCG_OEM_ecc_p256_Test_CertChain.pem](../examples/certificate_chains/oem/ecc/chain/TCG_OEM_ecc_p256_Test_CertChain.pem)
    * [TCG_OEM_ecc_p384_Test_CertChain.pem](../examples/certificate_chains/oem/ecc/chain/TCG_OEM_ecc_p384_Test_CertChain.pem)
    * [TCG_OEM_ecc_p521_Test_CertChain.pem](../examples/certificate_chains/oem/ecc/chain/TCG_OEM_ecc_p521_Test_CertChain.pem)
    * [TCG_OEM_ecc_p256_TestCA_Leaf.pem](../examples/certificate_chains/oem/ecc/leaf/TCG_OEM_ecc_p256_TestCA_Leaf.pem)
    * [TCG_OEM_ecc_p384_TestCA_Leaf.pem](../examples/certificate_chains/oem/ecc/leaf/TCG_OEM_ecc_p384_TestCA_Leaf.pem)
    * [TCG_OEM_ecc_p521_TestCA_Leaf.pem](../examples/certificate_chains/oem/ecc/leaf/TCG_OEM_ecc_p521_TestCA_Leaf.pem)
    * [TCG_OEM_ecc_p256_TestRootCA.pem](../examples/certificate_chains/oem/ecc/root/TCG_OEM_ecc_p256_TestRootCA.pem)
    * [TCG_OEM_ecc_p384_TestRootCA.pem](../examples/certificate_chains/oem/ecc/root/TCG_OEM_ecc_p384_TestRootCA.pem)
    * [TCG_OEM_ecc_p521_TestRootCA.pem](../examples/certificate_chains/oem/ecc/root/TCG_OEM_ecc_p521_TestRootCA.pem)
  3. Run:
    * [create_certificate_chains.sh](create_certificate_chains.sh)
    * [check_all_certs.sh](check_all_certs.sh)    
  </details>
## Notes:

### Certificate Chains:

* Running [create_certificate_chains.sh](create_certificate_chains.sh) will create:
  * A `scripts/config/ca` folder which will have a OpenSSL database which tracks certificate serial numbers. 
  * A `scripts/keys` folder (if it does not already exist), in which private keys are generated to be used in CA creation. Some of these keys are downloaded from [RFC 9500](https://datatracker.ietf.org/doc/rfc9500/).
* Root CA certificate serial numbers begin at decimal 1 and increment across the generated certificate chains. Leaf CA serial numbers start at decimal 80 and increment by one for each leaf.
* Three ECC certificate chains were created for p256, p384, and p521 curves.
* The certificate chain `.pem` files include extra OpenSSL text and can be viewed using a standard text editor.

<details>
<summary>Example OpenSSL text output for <code>TCG_OEM_ecc_p256_TestCA_Leaf.pem</code></summary>

```
Certificate:
    Data:
        Version: 3 (0x2)
        Serial Number: 80 (0x50)
        Signature Algorithm: ecdsa-with-SHA256
        Issuer: C=US, O=TCG, OU=Testing, CN=Example ecc_p256 Test OEM Root CA
        Validity
            Not Before: Oct 14 18:19:53 2026 GMT
            Not After : Oct 13 18:19:53 2076 GMT
        Subject: C=US, O=TCG, OU=Testing, CN=Example ecc_p256 Test OEM Leaf AC Signer
        Subject Public Key Info:
            Public Key Algorithm: id-ecPublicKey
                Public-Key: (256 bit)
                pub:
                    04:5e:82:f4:60:ba:89:b8:38:8d:46:db:c0:53:3e:
                    5c:c2:d3:01:a9:0a:08:d4:96:e8:92:a9:98:f1:9f:
                    10:52:89:2b:a3:04:11:27:69:f4:cd:8e:0c:38:99:
                    86:de:3a:15:4f:da:bc:c0:d6:61:8c:66:d0:f9:a7:
                    87:33:e6:ef:a2
                ASN1 OID: prime256v1
                NIST CURVE: P-256
        X509v3 extensions:
            X509v3 Basic Constraints: critical
                CA:FALSE
            X509v3 Key Usage: critical
                Digital Signature
            X509v3 Subject Key Identifier: 
                53:59:25:BC:30:AB:52:EF:14:31:98:A4:5B:DB:CB:2C:DA:DD:FC:FF
            X509v3 Authority Key Identifier: 
                5B:70:A7:98:17:F7:9F:F6:37:D2:F7:E3:DC:44:6C:21:09:D7:BB:D4
            Authority Information Access: 
                CA Issuers - URI:https://example.invalid/certs
            X509v3 CRL Distribution Points: 
                Full Name:
                  URI:https://example.invalid/crl

    Signature Algorithm: ecdsa-with-SHA256
    Signature Value:
        30:44:02:20:51:03:f8:7e:9c:a7:2d:8e:1d:f8:f1:6a:9e:f2:
        b9:61:0b:1a:11:cd:19:5f:91:8b:7b:be:11:7f:07:ce:0f:35:
        02:20:49:52:85:0a:7e:dd:aa:44:b9:02:22:bf:9a:d8:ce:86:
        b0:e8:71:e9:96:2a:25:ad:26:27:82:88:00:c1:43:fe
```

</details>

### TPM EK Certificates:

* EK Certs produced by [create_tpm_endorsement_certs.sh](create_tpm_endorsement_certs.sh) are given serial numbers that start with decimal 4096 and gets incremented by 1 for each cert.
* Three ECC EK Certs were created for p256, p384, and p521 curves.
* The EK cert `.pem` files include extra OpenSSL text and can be viewed using a standard text editor.

<details>
<summary>Example OpenSSL text output for <code>TCG_EK_ecc_p256_Test.pem</code></summary>

```
Certificate:
    Data:
        Version: 3 (0x2)
        Serial Number: 4096 (0x1000)
        Signature Algorithm: ecdsa-with-SHA256
        Issuer: C=US, O=TCG, OU=Testing, CN=Example ecc_p256 Test TPM Leaf CA
        Validity
            Not Before: Oct 14 18:19:54 2026 GMT
            Not After : Oct 14 18:19:54 2071 GMT
        Subject: 
        Subject Public Key Info:
            Public Key Algorithm: id-ecPublicKey
                Public-Key: (256 bit)
                pub:
                    04:1b:7b:1f:d1:de:0e:2a:ef:e1:f1:c1:59:f7:10:
                    c4:c0:3a:b0:a3:94:51:0b:d8:d5:66:31:64:d3:2e:
                    85:f1:34:86:61:74:79:9b:05:3e:18:5a:31:69:ef:
                    e3:c6:0e:d5:c7:eb:ac:b5:05:5e:80:16:cc:01:73:
                    f5:d4:bd:88:dd
                ASN1 OID: prime256v1
                NIST CURVE: P-256
        X509v3 extensions:
            X509v3 Key Usage: critical
                Key Agreement
            X509v3 Subject Key Identifier: 
                05:91:76:EB:6B:A1:94:8D:6B:09:FF:80:3D:D8:B1:8C:0C:7C:F1:FC
            X509v3 Authority Key Identifier: 
                5F:9A:EE:3D:17:B8:1E:B7:96:D6:BB:EE:EB:9A:E3:99:61:DF:6D:24
            Authority Information Access: 
                CA Issuers - URI:https://example.invalid/certs/
            X509v3 CRL Distribution Points: 
                Full Name:
                  URI:https://example.invalid/crl

            X509v3 Basic Constraints: critical
                CA:FALSE
            X509v3 Certificate Policies: 
                Policy: 2.16.840.1.101.3.1.48
            X509v3 Extended Key Usage: 
                Endorsement Key Certificate
            X509v3 Subject Alternative Name: critical
                DirName:/tcg-at-tpmManufacturer=id:54535430/tcg-at-tpmModel=ABCDEF123456/tcg-at-tpmVersion=id:00000001
            X509v3 Subject Directory Attributes: 
                TPM Specification:
    0:d=0  hl=2 l=  11 cons: SEQUENCE          
    2:d=1  hl=2 l=   3 prim:  UTF8STRING        :2.0
    7:d=1  hl=2 l=   1 prim:  INTEGER           :00
   10:d=1  hl=2 l=   1 prim:  INTEGER           :63

                TPM Security Assertions:
    0:d=0  hl=4 l= 326 cons: SEQUENCE          
    4:d=1  hl=2 l=   1 prim:  cont [ 0 ]        
    7:d=1  hl=2 l=   1 prim:  cont [ 1 ]        
   10:d=1  hl=2 l=   1 prim:  cont [ 2 ]        
   13:d=1  hl=4 l= 260 cons:  cont [ 3 ]        
   17:d=2  hl=2 l=   3 prim:   IA5STRING         :3.1
   22:d=2  hl=2 l=   1 prim:   ENUMERATED        :01
   25:d=2  hl=2 l=   1 prim:   ENUMERATED        :00
   28:d=2  hl=2 l=   1 prim:   cont [ 0 ]        
   31:d=2  hl=2 l=   5 prim:   cont [ 1 ]        
   38:d=2  hl=2 l= 114 cons:   cont [ 2 ]        
   40:d=3  hl=2 l=  30 prim:    IA5STRING         :https://example.invalid/cc-uri
   72:d=3  hl=2 l=  13 cons:    SEQUENCE          
   74:d=4  hl=2 l=   9 prim:     OBJECT            :rsaEncryption
   85:d=4  hl=2 l=   0 prim:     NULL              
   87:d=3  hl=2 l=  65 prim:    BIT STRING        
      0000 - 00                                                .
  154:d=2  hl=2 l=   5 prim:   cont [ 3 ]        
  161:d=2  hl=2 l= 114 cons:   cont [ 4 ]        
  163:d=3  hl=2 l=  30 prim:    IA5STRING         :https://example.invalid/cc-uri
  195:d=3  hl=2 l=  13 cons:    SEQUENCE          
  197:d=4  hl=2 l=   9 prim:     OBJECT            :rsaEncryption
  208:d=4  hl=2 l=   0 prim:     NULL              
  210:d=3  hl=2 l=  65 prim:    BIT STRING        
      0000 - 00                                                .
  277:d=1  hl=2 l=  10 cons:  cont [ 4 ]        
  279:d=2  hl=2 l=   5 prim:   IA5STRING         :140-2
  286:d=2  hl=2 l=   1 prim:   ENUMERATED        :01
  289:d=1  hl=2 l=   1 prim:  cont [ 5 ]        
  292:d=1  hl=2 l=  36 prim:  IA5STRING         :https://example.invalid/iso9000-cert


    Signature Algorithm: ecdsa-with-SHA256
    Signature Value:
        30:45:02:20:08:36:eb:7a:8d:72:cd:16:0d:ff:ee:a9:8a:04:
        c2:f3:9f:1d:4c:68:b3:64:c6:b5:9c:eb:a8:56:46:67:19:01:
        02:21:00:87:7b:86:f8:d4:16:5b:a6:3e:bb:0a:f7:bc:83:74:
        56:35:cc:16:47:00:e9:d0:52:0c:ce:76:88:a1:43:41:6d
```

</details>

### Platform Certificates:

* `scripts/config` contains configuration-file subdirectories corresponding to versions of [TCG Platform Certificate Profile](https://trustedcomputinggroup.org/resource/tcg-platform-certificate-profile/). These configuration files are used by PACCOR when running `create_platform_certs.sh`.
* Each Platform Certificate has a unique certificate serial number, assigned through PACCOR's `--serial` option, starting at 20 and incrementing by 1 for each certificate that is created.
* Certificates that describe the same physical platform use the same Platform Serial Number in the Platform Certificate attributes. Therefore, a Delta Platform Certificate uses the same Platform Serial Number as the Base Platform Certificate it references, while retaining its own unique certificate serial number.
* Delta Platform Certs has 2 configuration files:
  * 1 config that reflects changed fields, which Paccor uses to create the Delta Platform Cert (such as [ComponentList_PCUseCase2.json](config/platform_certs_v1.1/ComponentList_PCUseCase2.json))
  * 1 config that reflects final state of the platform after changes, which Paccor uses to validate the Delta Platform Cert (such as [ComponentList_PCUseCase2_FinalState.json](config/platform_certs_v1.1/ComponentList_PCUseCase2_FinalState.json))
