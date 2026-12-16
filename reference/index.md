# Package index

## Data objects

- [`exampleNprcgenekeeprConfig`](https://github.com/rmsharp/nprcgenekeepr/reference/exampleNprcgenekeeprConfig.md)
  : Example nprcgenekeepr configuration file (loadable)
- [`examplePedigree`](https://github.com/rmsharp/nprcgenekeepr/reference/examplePedigree.md)
  : Example pedigree object (from ExamplePedigree.csv)
- [`finalRpt`](https://github.com/rmsharp/nprcgenekeepr/reference/finalRpt.md)
  : Genetic-value report list prior to ranking
- [`focalAnimals`](https://github.com/rmsharp/nprcgenekeepr/reference/focalAnimals.md)
  : Focal animal IDs from examplePedigree
- [`lacy1989Ped`](https://github.com/rmsharp/nprcgenekeepr/reference/lacy1989Ped.md)
  : Small hypothetical pedigree (Lacy 1989)
- [`lacy1989PedAlleles`](https://github.com/rmsharp/nprcgenekeepr/reference/lacy1989PedAlleles.md)
  : Gene-drop alleles for lacy1989Ped (5000 iterations)
- [`ped1Alleles`](https://github.com/rmsharp/nprcgenekeepr/reference/ped1Alleles.md)
  : Gene-drop alleles example (baboon pedigree)
- [`pedDuplicateIds`](https://github.com/rmsharp/nprcgenekeepr/reference/pedDuplicateIds.md)
  : Example studbook with a duplicated record
- [`pedFemaleSireMaleDam`](https://github.com/rmsharp/nprcgenekeepr/reference/pedFemaleSireMaleDam.md)
  : Example studbook with sex-mismatched parents
- [`pedGood`](https://github.com/rmsharp/nprcgenekeepr/reference/pedGood.md)
  : Valid example studbook (no QC errors)
- [`pedInvalidDates`](https://github.com/rmsharp/nprcgenekeepr/reference/pedInvalidDates.md)
  : Example studbook with invalid birth dates
- [`pedMissingBirth`](https://github.com/rmsharp/nprcgenekeepr/reference/pedMissingBirth.md)
  : Example studbook missing the birth date column
- [`pedOne`](https://github.com/rmsharp/nprcgenekeepr/reference/pedOne.md)
  : Raw pedigree-file fragment for testing (5 columns)
- [`pedSameMaleIsSireAndDam`](https://github.com/rmsharp/nprcgenekeepr/reference/pedSameMaleIsSireAndDam.md)
  : Example studbook with a male as both sire and dam
- [`pedSix`](https://github.com/rmsharp/nprcgenekeepr/reference/pedSix.md)
  : Raw pedigree-file fragment for testing (7 columns)
- [`pedWithGenotype`](https://github.com/rmsharp/nprcgenekeepr/reference/pedWithGenotype.md)
  : Pedigree with simulated genotypes (from qcPed)
- [`pedWithGenotypeReport`](https://github.com/rmsharp/nprcgenekeepr/reference/pedWithGenotypeReport.md)
  : Genetic-value report for pedWithGenotype
- [`qcBreeders`](https://github.com/rmsharp/nprcgenekeepr/reference/qcBreeders.md)
  : Potential breeder IDs (29 baboons)
- [`qcPed`](https://github.com/rmsharp/nprcgenekeepr/reference/qcPed.md)
  : Example quality-controlled baboon pedigree
- [`qcPedGvReport`](https://github.com/rmsharp/nprcgenekeepr/reference/qcPedGvReport.md)
  : Genetic-value report for qcPed
- [`rhesusGenotypes`](https://github.com/rmsharp/nprcgenekeepr/reference/rhesusGenotypes.md)
  : Rhesus genotypes (two haplotypes per animal)
- [`rhesusPedigree`](https://github.com/rmsharp/nprcgenekeepr/reference/rhesusPedigree.md)
  : Obfuscated rhesus pedigree object
- [`smallPed`](https://github.com/rmsharp/nprcgenekeepr/reference/smallPed.md)
  : Hypothetical 17-animal pedigree
- [`smallPedTree`](https://github.com/rmsharp/nprcgenekeepr/reference/smallPedTree.md)
  : Pedigree tree built from smallPed
- [`speciesGestation`](https://github.com/rmsharp/nprcgenekeepr/reference/speciesGestation.md)
  : Per-species reproductive parameters

## Major Features and Functions

Brief codebook and Major Functions

- [`nprcgenekeepr`](https://github.com/rmsharp/nprcgenekeepr/reference/nprcgenekeepr-package.md)
  [`nprcgenekeepr-package`](https://github.com/rmsharp/nprcgenekeepr/reference/nprcgenekeepr-package.md)
  : nprcgenekeepr: Genetic Tools for Colony Management

## Primary interactive functions

Funtions designed for interactive use

- [`addBackSecondParents()`](https://github.com/rmsharp/nprcgenekeepr/reference/addBackSecondParents.md)
  : Add back second parents to a trimmed pedigree
- [`addGenotype()`](https://github.com/rmsharp/nprcgenekeepr/reference/addGenotype.md)
  : Add genotype data to pedigree file
- [`addParents()`](https://github.com/rmsharp/nprcgenekeepr/reference/addParents.md)
  : Add parents
- [`addUIds()`](https://github.com/rmsharp/nprcgenekeepr/reference/addUIds.md)
  : Add placeholder IDs for unknown parents
- [`assignAlleles()`](https://github.com/rmsharp/nprcgenekeepr/reference/assignAlleles.md)
  : Assign parent alleles randomly
- [`buildMarkerGenotypeMatrix()`](https://github.com/rmsharp/nprcgenekeepr/reference/buildMarkerGenotypeMatrix.md)
  : Pivot a long-format marker genotype table into a wide genotype
  matrix
- [`calcA()`](https://github.com/rmsharp/nprcgenekeepr/reference/calcA.md)
  : Count each individual's rare alleles per simulation
- [`calcAge()`](https://github.com/rmsharp/nprcgenekeepr/reference/calcAge.md)
  : Calculate animal ages
- [`calcFE()`](https://github.com/rmsharp/nprcgenekeepr/reference/calcFE.md)
  : Calculate founder equivalents
- [`calcFEFG()`](https://github.com/rmsharp/nprcgenekeepr/reference/calcFEFG.md)
  : Calculate founder equivalents and founder genome equivalents
- [`calcFG()`](https://github.com/rmsharp/nprcgenekeepr/reference/calcFG.md)
  : Calculate founder genome equivalents
- [`calcFGSE()`](https://github.com/rmsharp/nprcgenekeepr/reference/calcFGSE.md)
  : Calculate the standard error of founder genome equivalents
- [`calcGU()`](https://github.com/rmsharp/nprcgenekeepr/reference/calcGU.md)
  : Calculate genome uniqueness for each population ID
- [`calcRetention()`](https://github.com/rmsharp/nprcgenekeepr/reference/calcRetention.md)
  : Calculate allelic retention
- [`checkGenotypeFile()`](https://github.com/rmsharp/nprcgenekeepr/reference/checkGenotypeFile.md)
  : Check genotype file
- [`checkMarkerGenotypeFile()`](https://github.com/rmsharp/nprcgenekeepr/reference/checkMarkerGenotypeFile.md)
  : Check a long-format multi-locus marker genotype file
- [`checkParentAge()`](https://github.com/rmsharp/nprcgenekeepr/reference/checkParentAge.md)
  : Check parent ages against a minimum age
- [`correctParentSex()`](https://github.com/rmsharp/nprcgenekeepr/reference/correctParentSex.md)
  : Correct the sex of animals listed as a sire or dam
- [`countLoops()`](https://github.com/rmsharp/nprcgenekeepr/reference/countLoops.md)
  : Count the number of loops in a pedigree tree
- [`createExampleFiles()`](https://github.com/rmsharp/nprcgenekeepr/reference/createExampleFiles.md)
  : Create example pedigree and ID-list CSV files
- [`createPedTree()`](https://github.com/rmsharp/nprcgenekeepr/reference/createPedTree.md)
  : Create a pedigree tree (PedTree)
- [`findGeneration()`](https://github.com/rmsharp/nprcgenekeepr/reference/findGeneration.md)
  : Determine the generation number for each ID
- [`findLoops()`](https://github.com/rmsharp/nprcgenekeepr/reference/findLoops.md)
  : Find loops in a pedigree tree
- [`findPedigreeNumber()`](https://github.com/rmsharp/nprcgenekeepr/reference/findPedigreeNumber.md)
  : Determine the pedigree number for each ID
- [`geneDrop()`](https://github.com/rmsharp/nprcgenekeepr/reference/geneDrop.md)
  : Simulate gene dropping through a pedigree
- [`getAncestors()`](https://github.com/rmsharp/nprcgenekeepr/reference/getAncestors.md)
  : Recursively collect an individual's ancestors
- [`getDatedFilename()`](https://github.com/rmsharp/nprcgenekeepr/reference/getDatedFilename.md)
  : Prepend the date and time to a file name
- [`getDemographics()`](https://github.com/rmsharp/nprcgenekeepr/reference/getDemographics.md)
  : Get demographic data
- [`getFocalAnimalPed()`](https://github.com/rmsharp/nprcgenekeepr/reference/getFocalAnimalPed.md)
  : Get pedigree based on list of focal animals
- [`getFocalAnimalPedFromFile()`](https://github.com/rmsharp/nprcgenekeepr/reference/getFocalAnimalPedFromFile.md)
  : Get a focal-animal pedigree from a pedigree file
- [`getGenotypes()`](https://github.com/rmsharp/nprcgenekeepr/reference/getGenotypes.md)
  : Get genotypes from file
- [`getGVGenotype()`](https://github.com/rmsharp/nprcgenekeepr/reference/getGVGenotype.md)
  : Extract genotype data for a genetic value report
- [`getGVPopulation()`](https://github.com/rmsharp/nprcgenekeepr/reference/getGVPopulation.md)
  : Get the population of interest for the Genetic Value analysis
- [`getLkDirectAncestors()`](https://github.com/rmsharp/nprcgenekeepr/reference/getLkDirectAncestors.md)
  : Get the direct ancestors of selected animals
- [`getLkDirectRelatives()`](https://github.com/rmsharp/nprcgenekeepr/reference/getLkDirectRelatives.md)
  : Get the direct relatives of selected animals from the LabKey EHR
- [`getPedigree()`](https://github.com/rmsharp/nprcgenekeepr/reference/getPedigree.md)
  : Get pedigree from file
- [`getPedMaxAge()`](https://github.com/rmsharp/nprcgenekeepr/reference/getPedMaxAge.md)
  : Get the maximum age of any animal in the pedigree
- [`getPossibleCols()`](https://github.com/rmsharp/nprcgenekeepr/reference/getPossibleCols.md)
  : Get possible column names for a studbook
- [`getPyramidPlot()`](https://github.com/rmsharp/nprcgenekeepr/reference/getPyramidPlot.md)
  : Create an age-sex pyramid plot of a pedigree
- [`getRequiredCols()`](https://github.com/rmsharp/nprcgenekeepr/reference/getRequiredCols.md)
  : Get required column names for a studbook
- [`getSiteInfo()`](https://github.com/rmsharp/nprcgenekeepr/reference/getSiteInfo.md)
  : Get site information
- [`kinship()`](https://github.com/rmsharp/nprcgenekeepr/reference/kinship.md)
  : Generate a kinship matrix
- [`makeExamplePedigreeFile()`](https://github.com/rmsharp/nprcgenekeepr/reference/makeExamplePedigreeFile.md)
  : Write copy of nprcgenekeepr::examplePedigree into a file
- [`markerExpectedHeterozygosity()`](https://github.com/rmsharp/nprcgenekeepr/reference/markerExpectedHeterozygosity.md)
  : Compute per-locus and population-wide expected heterozygosity
- [`markerKinship()`](https://github.com/rmsharp/nprcgenekeepr/reference/markerKinship.md)
  : Estimate pairwise kinship directly from marker genotypes
  (KING-robust)
- [`markerObservedHeterozygosity()`](https://github.com/rmsharp/nprcgenekeepr/reference/markerObservedHeterozygosity.md)
  : Compute per-animal observed heterozygosity from marker genotypes
- [`markerParentageExclusion()`](https://github.com/rmsharp/nprcgenekeepr/reference/markerParentageExclusion.md)
  : Flag Mendelian-inconsistent recorded parents from marker genotypes
- [`obfuscateDate()`](https://github.com/rmsharp/nprcgenekeepr/reference/obfuscateDate.md)
  : Obfuscate dates with a random day offset
- [`obfuscateId()`](https://github.com/rmsharp/nprcgenekeepr/reference/obfuscateId.md)
  : Create ID aliases of a specified length
- [`obfuscatePed()`](https://github.com/rmsharp/nprcgenekeepr/reference/obfuscatePed.md)
  : Obfuscate a pedigree by aliasing IDs and shifting dates
- [`print(`*`<summary.nprcgenekeeprErr>`*`)`](https://github.com/rmsharp/nprcgenekeepr/reference/print.md)
  [`print(`*`<summary.nprcgenekeeprGV>`*`)`](https://github.com/rmsharp/nprcgenekeepr/reference/print.md)
  : Print an nprcgenekeepr summary object
- [`qcStudbook()`](https://github.com/rmsharp/nprcgenekeepr/reference/qcStudbook.md)
  : Run quality control on a studbook or pedigree
- [`rankCombined()`](https://github.com/rmsharp/nprcgenekeepr/reference/rankCombined.md)
  : Rank animals by the app's Combined (kinship - uniqueness) score
- [`rankSubjects()`](https://github.com/rmsharp/nprcgenekeepr/reference/rankSubjects.md)
  : Rank animals by genetic value
- [`kinMatrix2LongForm()`](https://github.com/rmsharp/nprcgenekeepr/reference/kinMatrix2LongForm.md)
  : Reformat a kinship matrix into long form
- [`removeDuplicates()`](https://github.com/rmsharp/nprcgenekeepr/reference/removeDuplicates.md)
  : Remove duplicate records from pedigree
- [`removeUninformativeFounders()`](https://github.com/rmsharp/nprcgenekeepr/reference/removeUninformativeFounders.md)
  : Remove uninformative founders
- [`removeUnknownAnimals()`](https://github.com/rmsharp/nprcgenekeepr/reference/removeUnknownAnimals.md)
  : Remove placeholder animals added for unknown parents
- [`runGeneKeepR()`](https://github.com/rmsharp/nprcgenekeepr/reference/runGeneKeepR.md)
  : Run the GeneKeepR Shiny Application
- [`shrinkPedigree()`](https://github.com/rmsharp/nprcgenekeepr/reference/shrinkPedigree.md)
  : Shrink a pedigree to fit within a bit-size budget
- [`trimPedigree()`](https://github.com/rmsharp/nprcgenekeepr/reference/trimPedigree.md)
  : Trim a pedigree to a group's ancestors
- [`summary(`*`<nprcgenekeeprErr>`*`)`](https://github.com/rmsharp/nprcgenekeepr/reference/summary.md)
  [`summary(`*`<nprcgenekeeprGV>`*`)`](https://github.com/rmsharp/nprcgenekeepr/reference/summary.md)
  : Summarize a studbook quality-control error list

## All exposed functions

- [`addAnimalsWithNoRelative()`](https://github.com/rmsharp/nprcgenekeepr/reference/addAnimalsWithNoRelative.md)
  : Add an NA value for animals with no relative
- [`addBackSecondParents()`](https://github.com/rmsharp/nprcgenekeepr/reference/addBackSecondParents.md)
  : Add back second parents to a trimmed pedigree
- [`addGenotype()`](https://github.com/rmsharp/nprcgenekeepr/reference/addGenotype.md)
  : Add genotype data to pedigree file
- [`addIdRecords()`](https://github.com/rmsharp/nprcgenekeepr/reference/addIdRecords.md)
  : Add ego records with NA parent IDs
- [`addParents()`](https://github.com/rmsharp/nprcgenekeepr/reference/addParents.md)
  : Add parents
- [`addSexAndAgeToGroup()`](https://github.com/rmsharp/nprcgenekeepr/reference/addSexAndAgeToGroup.md)
  : Build a group data frame with ID, sex, and age
- [`addUIds()`](https://github.com/rmsharp/nprcgenekeepr/reference/addUIds.md)
  : Add placeholder IDs for unknown parents
- [`alleleFreq()`](https://github.com/rmsharp/nprcgenekeepr/reference/alleleFreq.md)
  : Count each allele in a vector
- [`appendColonySnapshot()`](https://github.com/rmsharp/nprcgenekeepr/reference/appendColonySnapshot.md)
  : Append a colony snapshot to a snapshot history
- [`applyKinshipOverrides()`](https://github.com/rmsharp/nprcgenekeepr/reference/applyKinshipOverrides.md)
  : Apply outside-information kinship overrides to a kinship matrix
- [`appServer()`](https://github.com/rmsharp/nprcgenekeepr/reference/appServer.md)
  : Main Application Server for nprcgenekeepr
- [`appUI()`](https://github.com/rmsharp/nprcgenekeepr/reference/appUI.md)
  : Main Application UI for nprcgenekeepr
- [`assignAlleles()`](https://github.com/rmsharp/nprcgenekeepr/reference/assignAlleles.md)
  : Assign parent alleles randomly
- [`backfillColonySnapshots()`](https://github.com/rmsharp/nprcgenekeepr/reference/backfillColonySnapshots.md)
  : Rebuild earlier colony snapshots from a pedigree's birth and exit
  dates
- [`buildMarkerGenotypeMatrix()`](https://github.com/rmsharp/nprcgenekeepr/reference/buildMarkerGenotypeMatrix.md)
  : Pivot a long-format marker genotype table into a wide genotype
  matrix
- [`calcA()`](https://github.com/rmsharp/nprcgenekeepr/reference/calcA.md)
  : Count each individual's rare alleles per simulation
- [`calcAge()`](https://github.com/rmsharp/nprcgenekeepr/reference/calcAge.md)
  : Calculate animal ages
- [`calcFE()`](https://github.com/rmsharp/nprcgenekeepr/reference/calcFE.md)
  : Calculate founder equivalents
- [`calcFEFG()`](https://github.com/rmsharp/nprcgenekeepr/reference/calcFEFG.md)
  : Calculate founder equivalents and founder genome equivalents
- [`calcFG()`](https://github.com/rmsharp/nprcgenekeepr/reference/calcFG.md)
  : Calculate founder genome equivalents
- [`calcFGSE()`](https://github.com/rmsharp/nprcgenekeepr/reference/calcFGSE.md)
  : Calculate the standard error of founder genome equivalents
- [`calcGeneDiversity()`](https://github.com/rmsharp/nprcgenekeepr/reference/calcGeneDiversity.md)
  : Calculate gene diversity from founder genome equivalents
- [`calcGU()`](https://github.com/rmsharp/nprcgenekeepr/reference/calcGU.md)
  : Calculate genome uniqueness for each population ID
- [`calcGUSE()`](https://github.com/rmsharp/nprcgenekeepr/reference/calcGUSE.md)
  : Calculate the standard error of genome uniqueness
- [`calcKurtosis()`](https://github.com/rmsharp/nprcgenekeepr/reference/calcKurtosis.md)
  : Calculate bias-adjusted sample excess kurtosis
- [`calcNeSexRatio()`](https://github.com/rmsharp/nprcgenekeepr/reference/calcNeSexRatio.md)
  : Calculate the demographic sex-ratio effective population size
- [`calcNeVariance()`](https://github.com/rmsharp/nprcgenekeepr/reference/calcNeVariance.md)
  : Calculate the variance effective population size
- [`calcRetention()`](https://github.com/rmsharp/nprcgenekeepr/reference/calcRetention.md)
  : Calculate allelic retention
- [`calcSkewness()`](https://github.com/rmsharp/nprcgenekeepr/reference/calcSkewness.md)
  : Calculate bias-adjusted sample skewness
- [`calcSnapshotDeltas()`](https://github.com/rmsharp/nprcgenekeepr/reference/calcSnapshotDeltas.md)
  : Compare two colony snapshots metric by metric
- [`calculateSexRatio()`](https://github.com/rmsharp/nprcgenekeepr/reference/calculateSexRatio.md)
  : Calculate the sex ratio of a set of animals
- [`checkAncestryRules()`](https://github.com/rmsharp/nprcgenekeepr/reference/checkAncestryRules.md)
  : Validate an ancestry compatibility rules table
- [`checkChangedColsLst()`](https://github.com/rmsharp/nprcgenekeepr/reference/checkChangedColsLst.md)
  : Check a changed-columns list for non-empty fields
- [`checkCrossCenterMapping()`](https://github.com/rmsharp/nprcgenekeepr/reference/checkCrossCenterMapping.md)
  : Collect every cross-center identity-mapping problem, without
  stopping
- [`checkErrorLst()`](https://github.com/rmsharp/nprcgenekeepr/reference/checkErrorLst.md)
  : Check an error list for non-empty fields
- [`checkGenotypeFile()`](https://github.com/rmsharp/nprcgenekeepr/reference/checkGenotypeFile.md)
  : Check genotype file
- [`checkKinshipOverrides()`](https://github.com/rmsharp/nprcgenekeepr/reference/checkKinshipOverrides.md)
  : Validate a kinship overrides table
- [`checkLinkageMarkerGenotypeFile()`](https://github.com/rmsharp/nprcgenekeepr/reference/checkLinkageMarkerGenotypeFile.md)
  : Check a long-format multi-locus marker genotype file,
  multiallelic-tolerant
- [`checkLocusMetadata()`](https://github.com/rmsharp/nprcgenekeepr/reference/checkLocusMetadata.md)
  : Check a locus-metadata sidecar table and classify per-locus coverage
- [`checkMarkerGenotypeFile()`](https://github.com/rmsharp/nprcgenekeepr/reference/checkMarkerGenotypeFile.md)
  : Check a long-format multi-locus marker genotype file
- [`checkMhcHaplotypeFile()`](https://github.com/rmsharp/nprcgenekeepr/reference/checkMhcHaplotypeFile.md)
  : Check a wide-format MHC haplotype designation file
- [`checkParentAge()`](https://github.com/rmsharp/nprcgenekeepr/reference/checkParentAge.md)
  : Check parent ages against a minimum age
- [`checkRequiredCols()`](https://github.com/rmsharp/nprcgenekeepr/reference/checkRequiredCols.md)
  : Check column names for required columns
- [`checkSequenceGenotypeFile()`](https://github.com/rmsharp/nprcgenekeepr/reference/checkSequenceGenotypeFile.md)
  : Check a long-format sequence-derived marker genotype file
- [`checkSnapshotHistory()`](https://github.com/rmsharp/nprcgenekeepr/reference/checkSnapshotHistory.md)
  : Validate a colony snapshot-history table
- [`checkTwinRelations()`](https://github.com/rmsharp/nprcgenekeepr/reference/checkTwinRelations.md)
  : Validate a twin/zygosity relations table
- [`chooseAlleles()`](https://github.com/rmsharp/nprcgenekeepr/reference/chooseAlleles.md)
  : Combine two allele vectors by Mendelian sampling
- [`chooseDate()`](https://github.com/rmsharp/nprcgenekeepr/reference/chooseDate.md)
  : Choose the earlier or later of two dates
- [`computeGenomicROH()`](https://github.com/rmsharp/nprcgenekeepr/reference/computeGenomicROH.md)
  : Compute genomic Runs of Homozygosity (ROH) and F_ROH
- [`convertAncestry()`](https://github.com/rmsharp/nprcgenekeepr/reference/convertAncestry.md)
  : Convert ancestry information to a standard code
- [`convertDate()`](https://github.com/rmsharp/nprcgenekeepr/reference/convertDate.md)
  : Convert character date columns to Date type
- [`convertFromCenter()`](https://github.com/rmsharp/nprcgenekeepr/reference/convertFromCenter.md)
  : Convert from-center information to a logical value
- [`convertRelationships()`](https://github.com/rmsharp/nprcgenekeepr/reference/convertRelationships.md)
  : Convert pairwise kinship values to relationship categories
- [`convertSexCodes()`](https://github.com/rmsharp/nprcgenekeepr/reference/convertSexCodes.md)
  : Convert a sex indicator to a standardized code
- [`convertStatusCodes()`](https://github.com/rmsharp/nprcgenekeepr/reference/convertStatusCodes.md)
  : Convert status indicators to a standardized code
- [`correctParentSex()`](https://github.com/rmsharp/nprcgenekeepr/reference/correctParentSex.md)
  : Correct the sex of animals listed as a sire or dam
- [`countFirstOrder()`](https://github.com/rmsharp/nprcgenekeepr/reference/countFirstOrder.md)
  : Count first-order relatives
- [`countKinshipValues()`](https://github.com/rmsharp/nprcgenekeepr/reference/countKinshipValues.md)
  : Count kinship-value occurrences across simulated pedigrees
- [`countLoops()`](https://github.com/rmsharp/nprcgenekeepr/reference/countLoops.md)
  : Count the number of loops in a pedigree tree
- [`create_wkbk()`](https://github.com/rmsharp/nprcgenekeepr/reference/create_wkbk.md)
  : Create an Excel workbook with worksheets
- [`createColonySnapshot()`](https://github.com/rmsharp/nprcgenekeepr/reference/createColonySnapshot.md)
  : Create a colony snapshot row from a genetic value report
- [`createExampleFiles()`](https://github.com/rmsharp/nprcgenekeepr/reference/createExampleFiles.md)
  : Create example pedigree and ID-list CSV files
- [`createPedTree()`](https://github.com/rmsharp/nprcgenekeepr/reference/createPedTree.md)
  : Create a pedigree tree (PedTree)
- [`createSimKinships()`](https://github.com/rmsharp/nprcgenekeepr/reference/createSimKinships.md)
  : Build kinship matrices from simulated pedigrees
- [`cumulateSimKinships()`](https://github.com/rmsharp/nprcgenekeepr/reference/cumulateSimKinships.md)
  : Compute kinship summary statistics across simulations
- [`dataframe2string()`](https://github.com/rmsharp/nprcgenekeepr/reference/dataframe2string.md)
  : Convert a data frame to a character vector
- [`drawColonyOverview()`](https://github.com/rmsharp/nprcgenekeepr/reference/drawColonyOverview.md)
  : Draw a colony's maternal lines and the links between them
- [`drawPedigreeDiagram()`](https://github.com/rmsharp/nprcgenekeepr/reference/drawPedigreeDiagram.md)
  : Draw the Pedigree Browser's Diagram from a mating layout
- [`fillGroupMembersWithSexRatio()`](https://github.com/rmsharp/nprcgenekeepr/reference/fillGroupMembersWithSexRatio.md)
  : Form breeding groups to match a target sex ratio
- [`filterKinMatrix()`](https://github.com/rmsharp/nprcgenekeepr/reference/filterKinMatrix.md)
  : Filter a kinship matrix to selected IDs
- [`filterPairs()`](https://github.com/rmsharp/nprcgenekeepr/reference/filterPairs.md)
  : Filter kinship pairs by the animals' sexes
- [`filterReport()`](https://github.com/rmsharp/nprcgenekeepr/reference/filterReport.md)
  : Filter a genetic value report to selected animals
- [`filterThreshold()`](https://github.com/rmsharp/nprcgenekeepr/reference/filterThreshold.md)
  : Filter out kinship pairs below a threshold
- [`findGeneration()`](https://github.com/rmsharp/nprcgenekeepr/reference/findGeneration.md)
  : Determine the generation number for each ID
- [`findLoops()`](https://github.com/rmsharp/nprcgenekeepr/reference/findLoops.md)
  : Find loops in a pedigree tree
- [`findOffspring()`](https://github.com/rmsharp/nprcgenekeepr/reference/findOffspring.md)
  : Count total offspring for each animal
- [`findPedigreeNumber()`](https://github.com/rmsharp/nprcgenekeepr/reference/findPedigreeNumber.md)
  : Determine the pedigree number for each ID
- [`fixColumnNames()`](https://github.com/rmsharp/nprcgenekeepr/reference/fixColumnNames.md)
  : Standardize pedigree column names
- [`geneDrop()`](https://github.com/rmsharp/nprcgenekeepr/reference/geneDrop.md)
  : Simulate gene dropping through a pedigree
- [`get_and_or_list()`](https://github.com/rmsharp/nprcgenekeepr/reference/get_and_or_list.md)
  : Join a character vector into an and/or list
- [`get_elapsed_time_str()`](https://github.com/rmsharp/nprcgenekeepr/reference/get_elapsed_time_str.md)
  : Format the elapsed time since a start time
- [`getAncestors()`](https://github.com/rmsharp/nprcgenekeepr/reference/getAncestors.md)
  : Recursively collect an individual's ancestors
- [`getAnimalsWithHighKinship()`](https://github.com/rmsharp/nprcgenekeepr/reference/getAnimalsWithHighKinship.md)
  : List each animal's high-kinship relatives
- [`getAutoIdFormat()`](https://github.com/rmsharp/nprcgenekeepr/reference/getAutoIdFormat.md)
  : Get the auto-generated unknown-ID format
- [`getBoxWhiskerDescription()`](https://github.com/rmsharp/nprcgenekeepr/reference/getBoxWhiskerDescription.md)
  : Get Box and Whisker Plot Description
- [`getChangedColsTab()`](https://github.com/rmsharp/nprcgenekeepr/reference/getChangedColsTab.md)
  : Build the changed-columns tab panel
- [`getConfigFileName()`](https://github.com/rmsharp/nprcgenekeepr/reference/getConfigFileName.md)
  : Get the configuration file name for the system
- [`getCurrentAge()`](https://github.com/rmsharp/nprcgenekeepr/reference/getCurrentAge.md)
  : Calculate current age in years from a birth date
- [`getDatedFilename()`](https://github.com/rmsharp/nprcgenekeepr/reference/getDatedFilename.md)
  : Prepend the date and time to a file name
- [`getDateErrorsAndConvertDatesInPed()`](https://github.com/rmsharp/nprcgenekeepr/reference/getDateErrorsAndConvertDatesInPed.md)
  : Find date errors and convert dates in a pedigree
- [`getDemographics()`](https://github.com/rmsharp/nprcgenekeepr/reference/getDemographics.md)
  : Get demographic data
- [`getDescendantPedigree()`](https://github.com/rmsharp/nprcgenekeepr/reference/getDescendantPedigree.md)
  : Reduce a pedigree to a group and its descendants
- [`getEmptyErrorLst()`](https://github.com/rmsharp/nprcgenekeepr/reference/getEmptyErrorLst.md)
  : Create an empty errorLst object
- [`getErrorTab()`](https://github.com/rmsharp/nprcgenekeepr/reference/getErrorTab.md)
  : Build the error-list tab panel
- [`getFileDirectRelatives()`](https://github.com/rmsharp/nprcgenekeepr/reference/getFileDirectRelatives.md)
  : Get the direct relatives of selected animals from a pedigree file
- [`getFocalAnimalPed()`](https://github.com/rmsharp/nprcgenekeepr/reference/getFocalAnimalPed.md)
  : Get pedigree based on list of focal animals
- [`getFocalAnimalPedFromFile()`](https://github.com/rmsharp/nprcgenekeepr/reference/getFocalAnimalPedFromFile.md)
  : Get a focal-animal pedigree from a pedigree file
- [`getFounders()`](https://github.com/rmsharp/nprcgenekeepr/reference/getFounders.md)
  : Get the founder ids from a pedigree
- [`getGeneticDiversityStats()`](https://github.com/rmsharp/nprcgenekeepr/reference/getGeneticDiversityStats.md)
  : Assemble breeding-group genetic diversity heat-map statistics
- [`getGenotypes()`](https://github.com/rmsharp/nprcgenekeepr/reference/getGenotypes.md)
  : Get genotypes from file
- [`getGVGenotype()`](https://github.com/rmsharp/nprcgenekeepr/reference/getGVGenotype.md)
  : Extract genotype data for a genetic value report
- [`getGVPopulation()`](https://github.com/rmsharp/nprcgenekeepr/reference/getGVPopulation.md)
  : Get the population of interest for the Genetic Value analysis
- [`getIdsWithOneParent()`](https://github.com/rmsharp/nprcgenekeepr/reference/getIdsWithOneParent.md)
  : Get ids of animals with only one parent
- [`getIncludeColumns()`](https://github.com/rmsharp/nprcgenekeepr/reference/getIncludeColumns.md)
  : Get the superset of report-inclusion columns
- [`getLkDirectAncestors()`](https://github.com/rmsharp/nprcgenekeepr/reference/getLkDirectAncestors.md)
  : Get the direct ancestors of selected animals
- [`getLkDirectRelatives()`](https://github.com/rmsharp/nprcgenekeepr/reference/getLkDirectRelatives.md)
  : Get the direct relatives of selected animals from the LabKey EHR
- [`getMaternalLinePedigree()`](https://github.com/rmsharp/nprcgenekeepr/reference/getMaternalLinePedigree.md)
  : The pedigree of one maternal line and the sires of its young
- [`getOffspring()`](https://github.com/rmsharp/nprcgenekeepr/reference/getOffspring.md)
  : Get offspring to corresponding animal IDs provided
- [`getParents()`](https://github.com/rmsharp/nprcgenekeepr/reference/getParents.md)
  : Get parents to corresponding animal IDs provided
- [`getPedDirectRelatives()`](https://github.com/rmsharp/nprcgenekeepr/reference/getPedDirectRelatives.md)
  : Get the direct relatives of selected animals from a pedigree
- [`getPedigree()`](https://github.com/rmsharp/nprcgenekeepr/reference/getPedigree.md)
  : Get pedigree from file
- [`getPedMaxAge()`](https://github.com/rmsharp/nprcgenekeepr/reference/getPedMaxAge.md)
  : Get the maximum age of any animal in the pedigree
- [`getPossibleCols()`](https://github.com/rmsharp/nprcgenekeepr/reference/getPossibleCols.md)
  : Get possible column names for a studbook
- [`getPotentialParents()`](https://github.com/rmsharp/nprcgenekeepr/reference/getPotentialParents.md)
  **\[experimental\]** : Get potential parents for animals with unknown
  parents
- [`getPotentialSires()`](https://github.com/rmsharp/nprcgenekeepr/reference/getPotentialSires.md)
  : List potential sires
- [`getProbandPedigree()`](https://github.com/rmsharp/nprcgenekeepr/reference/getProbandPedigree.md)
  : Reduce a pedigree to probands and their ancestors
- [`getPyramidAgeDist()`](https://github.com/rmsharp/nprcgenekeepr/reference/getPyramidAgeDist.md)
  : Get the age distribution for the pedigree
- [`getPyramidPlot()`](https://github.com/rmsharp/nprcgenekeepr/reference/getPyramidPlot.md)
  : Create an age-sex pyramid plot of a pedigree
- [`getRequiredCols()`](https://github.com/rmsharp/nprcgenekeepr/reference/getRequiredCols.md)
  : Get required column names for a studbook
- [`getSiteInfo()`](https://github.com/rmsharp/nprcgenekeepr/reference/getSiteInfo.md)
  : Get site information
- [`getSpeciesGestation()`](https://github.com/rmsharp/nprcgenekeepr/reference/getSpeciesGestation.md)
  : Look up the maximum gestation period (days) for one or more species
- [`getSpeciesMinBreedingAge()`](https://github.com/rmsharp/nprcgenekeepr/reference/getSpeciesMinBreedingAge.md)
  : Look up the minimum breeding age (years) for one or more species and
  sexes
- [`getTokenList()`](https://github.com/rmsharp/nprcgenekeepr/reference/getTokenList.md)
  : Get tokens from a character vector of lines
- [`getVersion()`](https://github.com/rmsharp/nprcgenekeepr/reference/getVersion.md)
  : Get the version number of nprcgenekeepr
- [`groupAddAssign()`](https://github.com/rmsharp/nprcgenekeepr/reference/groupAddAssign.md)
  : Add animals to a breeding group or form new groups
- [`gvaConvergence()`](https://github.com/rmsharp/nprcgenekeepr/reference/gvaConvergence.md)
  : Recommend gene-drop iterations for a pedigree
- [`hasBothParents()`](https://github.com/rmsharp/nprcgenekeepr/reference/hasBothParents.md)
  : Check whether an animal has both parents
- [`hasGenotype()`](https://github.com/rmsharp/nprcgenekeepr/reference/hasGenotype.md)
  : Check for genotype data in dataframe
- [`headerDisplayNames()`](https://github.com/rmsharp/nprcgenekeepr/reference/headerDisplayNames.md)
  : Convert internal column names to display or header names
- [`is_valid_date_str()`](https://github.com/rmsharp/nprcgenekeepr/reference/is_valid_date_str.md)
  : Test whether a string is a valid date
- [`isFounder()`](https://github.com/rmsharp/nprcgenekeepr/reference/isFounder.md)
  : Identify the founders in a pedigree
- [`kinMatrix2LongForm()`](https://github.com/rmsharp/nprcgenekeepr/reference/kinMatrix2LongForm.md)
  : Reformat a kinship matrix into long form
- [`kinship()`](https://github.com/rmsharp/nprcgenekeepr/reference/kinship.md)
  : Generate a kinship matrix
- [`kinshipMatricesToKValues()`](https://github.com/rmsharp/nprcgenekeepr/reference/kinshipMatricesToKValues.md)
  : Build a kValue table from a list of kinship matrices
- [`kinshipMatrixToKValues()`](https://github.com/rmsharp/nprcgenekeepr/reference/kinshipMatrixToKValues.md)
  : Extract a kValue table from a kinship matrix
- [`loadSiteConfig()`](https://github.com/rmsharp/nprcgenekeepr/reference/loadSiteConfig.md)
  : Load the site configuration for the modular Shiny application
- [`loadSpeciesOverrides()`](https://github.com/rmsharp/nprcgenekeepr/reference/loadSpeciesOverrides.md)
  : Load user-configurable species reproductive-parameter overrides
- [`logModuleEvent()`](https://github.com/rmsharp/nprcgenekeepr/reference/logModuleEvent.md)
  : Log module events
- [`makeCEPH()`](https://github.com/rmsharp/nprcgenekeepr/reference/makeCEPH.md)
  : Make a CEPH-style pedigree for each id
- [`makeColonyOverview()`](https://github.com/rmsharp/nprcgenekeepr/reference/makeColonyOverview.md)
  : Group a colony into maternal lines and the links between them
- [`makeExamplePedigreeFile()`](https://github.com/rmsharp/nprcgenekeepr/reference/makeExamplePedigreeFile.md)
  : Write copy of nprcgenekeepr::examplePedigree into a file
- [`makeFounderStatsTable()`](https://github.com/rmsharp/nprcgenekeepr/reference/makeFounderStatsTable.md)
  : Create Founder Statistics HTML Table
- [`makeGeneticDiversityHeatmap()`](https://github.com/rmsharp/nprcgenekeepr/reference/makeGeneticDiversityHeatmap.md)
  : Make a genetic diversity heat map
- [`makeGeneticSummaryTable()`](https://github.com/rmsharp/nprcgenekeepr/reference/makeGeneticSummaryTable.md)
  : Create Genetic Summary Statistics HTML Table
- [`makeGroupMembers()`](https://github.com/rmsharp/nprcgenekeepr/reference/makeGroupMembers.md)
  : Make the initial groupMembers animal list
- [`makeGroupNum()`](https://github.com/rmsharp/nprcgenekeepr/reference/makeGroupNum.md)
  : Make the initial grpNum list
- [`makeGrpNum()`](https://github.com/rmsharp/nprcgenekeepr/reference/makeGrpNum.md)
  : Deprecated alias for makeGroupNum
- [`makePedigreeDiagramData()`](https://github.com/rmsharp/nprcgenekeepr/reference/makePedigreeDiagramData.md)
  : Convert a pedigree data frame into visNetwork-ready diagram data
- [`makePedigreeMatingLayout()`](https://github.com/rmsharp/nprcgenekeepr/reference/makePedigreeMatingLayout.md)
  : Combine the mating-unit forest into visNetwork-ready diagram data
- [`makeRelationClassesTable()`](https://github.com/rmsharp/nprcgenekeepr/reference/makeRelationClassesTable.md)
  : Make a relation classes table from kinship pairs
- [`makeSimPed()`](https://github.com/rmsharp/nprcgenekeepr/reference/makeSimPed.md)
  : Make a simulated pedigree from representative sires and dams
- [`mapIdsToObfuscated()`](https://github.com/rmsharp/nprcgenekeepr/reference/mapIdsToObfuscated.md)
  : Map IDs to Obfuscated IDs
- [`markerExpectedHeterozygosity()`](https://github.com/rmsharp/nprcgenekeepr/reference/markerExpectedHeterozygosity.md)
  : Compute per-locus and population-wide expected heterozygosity
- [`markerFst()`](https://github.com/rmsharp/nprcgenekeepr/reference/markerFst.md)
  : Compute a between-center allele-frequency differentiation statistic
  (Fst)
- [`markerKinship()`](https://github.com/rmsharp/nprcgenekeepr/reference/markerKinship.md)
  : Estimate pairwise kinship directly from marker genotypes
  (KING-robust)
- [`markerLdBlock()`](https://github.com/rmsharp/nprcgenekeepr/reference/markerLdBlock.md)
  : Compute a descriptive, same-chromosome pairwise LD/block statistic
- [`markerObservedHeterozygosity()`](https://github.com/rmsharp/nprcgenekeepr/reference/markerObservedHeterozygosity.md)
  : Compute per-animal observed heterozygosity from marker genotypes
- [`markerParentageExclusion()`](https://github.com/rmsharp/nprcgenekeepr/reference/markerParentageExclusion.md)
  : Flag Mendelian-inconsistent recorded parents from marker genotypes
- [`markerParentageLikelihood()`](https://github.com/rmsharp/nprcgenekeepr/reference/markerParentageLikelihood.md)
  : Rank candidate replacement parents by a multilocus likelihood (LOD)
  score
- [`markerRealizedRelatednessVariance()`](https://github.com/rmsharp/nprcgenekeepr/reference/markerRealizedRelatednessVariance.md)
  : Estimate the variance of realized relatedness around pedigree
  kinship
- [`meanKinship()`](https://github.com/rmsharp/nprcgenekeepr/reference/meanKinship.md)
  : Calculate mean kinship for each animal in a kinship matrix
- [`mhcHaplotypeCarriers()`](https://github.com/rmsharp/nprcgenekeepr/reference/mhcHaplotypeCarriers.md)
  : List the animals carrying each MHC haplotype
- [`mhcHaplotypeFrequency()`](https://github.com/rmsharp/nprcgenekeepr/reference/mhcHaplotypeFrequency.md)
  : Summarize MHC haplotype frequencies and flag rare haplotypes
- [`modBreedingGroupsServer()`](https://github.com/rmsharp/nprcgenekeepr/reference/modBreedingGroupsServer.md)
  : Breeding Groups Module - Server Function
- [`modBreedingGroupsUI()`](https://github.com/rmsharp/nprcgenekeepr/reference/modBreedingGroupsUI.md)
  : Breeding Groups Module - UI Function
- [`modCrossCenterIdentityServer()`](https://github.com/rmsharp/nprcgenekeepr/reference/modCrossCenterIdentityServer.md)
  : Cross-Center Identity Mapping Module - Server Function
- [`modCrossCenterIdentityUI()`](https://github.com/rmsharp/nprcgenekeepr/reference/modCrossCenterIdentityUI.md)
  : Cross-Center Identity Mapping Module - UI Function
- [`modDeidentifiedExportServer()`](https://github.com/rmsharp/nprcgenekeepr/reference/modDeidentifiedExportServer.md)
  : De-Identified Export Module - Server Function
- [`modDeidentifiedExportUI()`](https://github.com/rmsharp/nprcgenekeepr/reference/modDeidentifiedExportUI.md)
  : De-Identified Export Module - UI Function
- [`modGeneticDiversityServer()`](https://github.com/rmsharp/nprcgenekeepr/reference/modGeneticDiversityServer.md)
  : Genetic Diversity Module - Server Function
- [`modGeneticDiversityUI()`](https://github.com/rmsharp/nprcgenekeepr/reference/modGeneticDiversityUI.md)
  : Genetic Diversity Module - UI Function
- [`modGeneticValueServer()`](https://github.com/rmsharp/nprcgenekeepr/reference/modGeneticValueServer.md)
  : Genetic Value Analysis Module - Server Function
- [`modGeneticValueUI()`](https://github.com/rmsharp/nprcgenekeepr/reference/modGeneticValueUI.md)
  : Genetic Value Analysis Module - UI Function
- [`modGvAndBgDescServer()`](https://github.com/rmsharp/nprcgenekeepr/reference/modGvAndBgDescServer.md)
  : Genetic Value and Breeding Group Description Module - Server
  Function
- [`modGvAndBgDescUI()`](https://github.com/rmsharp/nprcgenekeepr/reference/modGvAndBgDescUI.md)
  : Genetic Value and Breeding Group Description Module - UI Function
- [`modInputServer()`](https://github.com/rmsharp/nprcgenekeepr/reference/modInputServer.md)
  : Data Input and Quality Control Module - Server Function
- [`modInputUI()`](https://github.com/rmsharp/nprcgenekeepr/reference/modInputUI.md)
  : Data Input and Quality Control Module - UI Function
- [`modMarkerGeneticsServer()`](https://github.com/rmsharp/nprcgenekeepr/reference/modMarkerGeneticsServer.md)
  : Marker Genetics Module - Server Function
- [`modMarkerGeneticsUI()`](https://github.com/rmsharp/nprcgenekeepr/reference/modMarkerGeneticsUI.md)
  : Marker Genetics Module - UI Function
- [`modMatePairServer()`](https://github.com/rmsharp/nprcgenekeepr/reference/modMatePairServer.md)
  : Mate Pair Analysis Module - Server Function
- [`modMatePairUI()`](https://github.com/rmsharp/nprcgenekeepr/reference/modMatePairUI.md)
  : Mate Pair Analysis Module - UI Function
- [`modORIPReportingServer()`](https://github.com/rmsharp/nprcgenekeepr/reference/modORIPReportingServer.md)
  : ORIP Reporting Module - Server Function
- [`modORIPReportingUI()`](https://github.com/rmsharp/nprcgenekeepr/reference/modORIPReportingUI.md)
  : ORIP Reporting Module - UI Function
- [`modPedigreeServer()`](https://github.com/rmsharp/nprcgenekeepr/reference/modPedigreeServer.md)
  : Pedigree Browser Module - Server Function
- [`modPedigreeUI()`](https://github.com/rmsharp/nprcgenekeepr/reference/modPedigreeUI.md)
  : Pedigree Browser Module - UI Function
- [`modPotentialParentsServer()`](https://github.com/rmsharp/nprcgenekeepr/reference/modPotentialParentsServer.md)
  : Potential Parents Module - Server Function
- [`modPotentialParentsUI()`](https://github.com/rmsharp/nprcgenekeepr/reference/modPotentialParentsUI.md)
  : Potential Parents Module - UI Function
- [`modPyramidServer()`](https://github.com/rmsharp/nprcgenekeepr/reference/modPyramidServer.md)
  : Age-Sex Pyramid Module - Server Function
- [`modPyramidUI()`](https://github.com/rmsharp/nprcgenekeepr/reference/modPyramidUI.md)
  : Age-Sex Pyramid Module - UI Function
- [`modSnapshotTrendsServer()`](https://github.com/rmsharp/nprcgenekeepr/reference/modSnapshotTrendsServer.md)
  : Genetic-Health Trends Module - Server Function
- [`modSnapshotTrendsUI()`](https://github.com/rmsharp/nprcgenekeepr/reference/modSnapshotTrendsUI.md)
  : Genetic-Health Trends Module - UI Function
- [`modSummaryStatsServer()`](https://github.com/rmsharp/nprcgenekeepr/reference/modSummaryStatsServer.md)
  : Summary Statistics Module - Server Function
- [`modSummaryStatsUI()`](https://github.com/rmsharp/nprcgenekeepr/reference/modSummaryStatsUI.md)
  : Summary Statistics Module - UI Function
- [`obfuscateDate()`](https://github.com/rmsharp/nprcgenekeepr/reference/obfuscateDate.md)
  : Obfuscate dates with a random day offset
- [`obfuscateGenomicROH()`](https://github.com/rmsharp/nprcgenekeepr/reference/obfuscateGenomicROH.md)
  : De-identify a computeGenomicROH() result table
- [`obfuscateGenotypeMatrix()`](https://github.com/rmsharp/nprcgenekeepr/reference/obfuscateGenotypeMatrix.md)
  : De-identify a sequence-scale genotype matrix
- [`obfuscateId()`](https://github.com/rmsharp/nprcgenekeepr/reference/obfuscateId.md)
  : Create ID aliases of a specified length
- [`obfuscateLdBlocks()`](https://github.com/rmsharp/nprcgenekeepr/reference/obfuscateLdBlocks.md)
  : De-identify a markerLdBlock() result table
- [`obfuscateMhcHaplotypes()`](https://github.com/rmsharp/nprcgenekeepr/reference/obfuscateMhcHaplotypes.md)
  : De-identify an MHC haplotype carrier table
- [`obfuscatePed()`](https://github.com/rmsharp/nprcgenekeepr/reference/obfuscatePed.md)
  : Obfuscate a pedigree by aliasing IDs and shifting dates
- [`obfuscateTwinRelations()`](https://github.com/rmsharp/nprcgenekeepr/reference/obfuscateTwinRelations.md)
  : De-identify a twin/zygosity relations table
- [`offspringCounts()`](https://github.com/rmsharp/nprcgenekeepr/reference/offspringCounts.md)
  : Tabulate offspring counts, optionally with the living offspring
- [`plotSnapshotTrends()`](https://github.com/rmsharp/nprcgenekeepr/reference/plotSnapshotTrends.md)
  : Plot colony genetic-health trends from a snapshot history
- [`previewBackfillSupport()`](https://github.com/rmsharp/nprcgenekeepr/reference/previewBackfillSupport.md)
  : Count what each date of a rebuilt series rests on, before building
  it
- [`processQcStudbookResult()`](https://github.com/rmsharp/nprcgenekeepr/reference/processQcStudbookResult.md)
  : Process qcStudbook Result into UI-Friendly Format
- [`qcStudbook()`](https://github.com/rmsharp/nprcgenekeepr/reference/qcStudbook.md)
  : Run quality control on a studbook or pedigree
- [`rankCombined()`](https://github.com/rmsharp/nprcgenekeepr/reference/rankCombined.md)
  : Rank animals by the app's Combined (kinship - uniqueness) score
- [`rankSubjects()`](https://github.com/rmsharp/nprcgenekeepr/reference/rankSubjects.md)
  : Rank animals by genetic value
- [`readAncestryRules()`](https://github.com/rmsharp/nprcgenekeepr/reference/readAncestryRules.md)
  : Read an ancestry compatibility rules table from a file
- [`readKinshipOverrides()`](https://github.com/rmsharp/nprcgenekeepr/reference/readKinshipOverrides.md)
  : Read a kinship overrides table from a file
- [`readSnapshotHistory()`](https://github.com/rmsharp/nprcgenekeepr/reference/readSnapshotHistory.md)
  : Read a colony snapshot-history table from a file
- [`readTwinRelations()`](https://github.com/rmsharp/nprcgenekeepr/reference/readTwinRelations.md)
  : Read a twin/zygosity relations table from a file
- [`removeAutoGenIds()`](https://github.com/rmsharp/nprcgenekeepr/reference/removeAutoGenIds.md)
  : Remove automatically generated IDs from pedigree
- [`removeDuplicates()`](https://github.com/rmsharp/nprcgenekeepr/reference/removeDuplicates.md)
  : Remove duplicate records from pedigree
- [`removeEarlyDates()`](https://github.com/rmsharp/nprcgenekeepr/reference/removeEarlyDates.md)
  : Remove dates before a specified year
- [`removePotentialSires()`](https://github.com/rmsharp/nprcgenekeepr/reference/removePotentialSires.md)
  : Remove potential sires from a list of IDs
- [`removeUninformativeFounders()`](https://github.com/rmsharp/nprcgenekeepr/reference/removeUninformativeFounders.md)
  : Remove uninformative founders
- [`removeUnknownAnimals()`](https://github.com/rmsharp/nprcgenekeepr/reference/removeUnknownAnimals.md)
  : Remove placeholder animals added for unknown parents
- [`reportAncestryViolations()`](https://github.com/rmsharp/nprcgenekeepr/reference/reportAncestryViolations.md)
  : Report ancestry-rule violations within formed groups
- [`reportGV()`](https://github.com/rmsharp/nprcgenekeepr/reference/reportGV.md)
  : Generate a genetic value report for a pedigree
- [`reportMatePairs()`](https://github.com/rmsharp/nprcgenekeepr/reference/reportMatePairs.md)
  : Report eligible individual mate pairs with kinship and genetic-value
  context
- [`resolveCrossCenterIds()`](https://github.com/rmsharp/nprcgenekeepr/reference/resolveCrossCenterIds.md)
  : Merge two centers' pedigrees via a curator-confirmed identity link
- [`runGeneKeepR()`](https://github.com/rmsharp/nprcgenekeepr/reference/runGeneKeepR.md)
  : Run the GeneKeepR Shiny Application
- [`runModularApp()`](https://github.com/rmsharp/nprcgenekeepr/reference/runModularApp.md)
  : Run the Modular Version of GeneKeepR (Deprecated)
- [`runQcStudbook()`](https://github.com/rmsharp/nprcgenekeepr/reference/runQcStudbook.md)
  : Run Quality Control on Studbook with UI-Friendly Results
- [`safeExecute()`](https://github.com/rmsharp/nprcgenekeepr/reference/safeExecute.md)
  : Execute an expression with error handling
- [`saveDataframesAsFiles()`](https://github.com/rmsharp/nprcgenekeepr/reference/saveDataframesAsFiles.md)
  : Write copy of dataframes to either CSV, TXT, or Excel file
- [`savePlotToFile()`](https://github.com/rmsharp/nprcgenekeepr/reference/savePlotToFile.md)
  : Save Plot to File
- [`set_seed()`](https://github.com/rmsharp/nprcgenekeepr/reference/set_seed.md)
  : Set a reproducible RNG seed across R versions
- [`setAutoIdFormat()`](https://github.com/rmsharp/nprcgenekeepr/reference/setAutoIdFormat.md)
  : Set the auto-generated unknown-ID format
- [`setExit()`](https://github.com/rmsharp/nprcgenekeepr/reference/setExit.md)
  : Set the exit date when no exit column exists
- [`setLabKeyDefaults()`](https://github.com/rmsharp/nprcgenekeepr/reference/setLabKeyDefaults.md)
  : Configure Rlabkey authentication for the current session
- [`setPopulation()`](https://github.com/rmsharp/nprcgenekeepr/reference/setPopulation.md)
  : Flag animals as the population of interest
- [`shouldShowChangedColsTab()`](https://github.com/rmsharp/nprcgenekeepr/reference/shouldShowChangedColsTab.md)
  : Determine if Changed Columns tab should be displayed
- [`shouldShowOripTab()`](https://github.com/rmsharp/nprcgenekeepr/reference/shouldShowOripTab.md)
  : Determine if the ORIP Reporting tab should be displayed
- [`shrinkPedigree()`](https://github.com/rmsharp/nprcgenekeepr/reference/shrinkPedigree.md)
  : Shrink a pedigree to fit within a bit-size budget
- [`summarizeKinshipValues()`](https://github.com/rmsharp/nprcgenekeepr/reference/summarizeKinshipValues.md)
  : Summarize simulated kinship values
- [`toCharacter()`](https://github.com/rmsharp/nprcgenekeepr/reference/toCharacter.md)
  : Force dataframe columns to character
- [`trimPedigree()`](https://github.com/rmsharp/nprcgenekeepr/reference/trimPedigree.md)
  : Trim a pedigree to a group's ancestors
- [`withinIntegerRange()`](https://github.com/rmsharp/nprcgenekeepr/reference/withinIntegerRange.md)
  : Get integer within a range
