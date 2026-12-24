IMAGE_NAME=akester/php
# GitLab registry image, e.g. registry.example.com/group/php (predefined CI variable)
GITLAB_IMAGE_NAME=$(CI_REGISTRY_IMAGE)

build-x86: compress
	packer build --only='*amd64*' .

build-arm: compress
	packer build --only='*arm64*' .

# Tag the locally built image for GitLab, then push to both registries
push-x86: login login-gitlab
	for t in debian-amd64-$(CI_COMMIT_BRANCH) debian-amd64-ssh-$(CI_COMMIT_BRANCH); do \
		docker push $(IMAGE_NAME):$$t && \
		docker tag $(IMAGE_NAME):$$t $(GITLAB_IMAGE_NAME):$$t && \
		docker push $(GITLAB_IMAGE_NAME):$$t || exit 1; \
	done

push-arm: login login-gitlab
	for t in debian-arm64-$(CI_COMMIT_BRANCH) debian-arm64-ssh-$(CI_COMMIT_BRANCH); do \
		docker push $(IMAGE_NAME):$$t && \
		docker tag $(IMAGE_NAME):$$t $(GITLAB_IMAGE_NAME):$$t && \
		docker push $(GITLAB_IMAGE_NAME):$$t || exit 1; \
	done


init:
	packer init .

bolt: 
	bolt module install

compress: init
	rm -f puppet.tar.gz
	tar -czvf puppet.tar.gz *.pp modules .modules

login:
	echo '${DOCKER_TOKEN}' | docker login --username akester --password-stdin

login-gitlab:
	echo '${CI_REGISTRY_PASSWORD}' | docker login --username '${CI_REGISTRY_USER}' --password-stdin '${CI_REGISTRY}'

# $(1) = image name
define push_manifests
	docker manifest create $(1):$(CI_COMMIT_BRANCH) $(1):debian-amd64-$(CI_COMMIT_BRANCH) $(1):debian-arm64-$(CI_COMMIT_BRANCH)
	docker manifest annotate $(1):$(CI_COMMIT_BRANCH) $(1):debian-arm64-$(CI_COMMIT_BRANCH) --os linux --arch arm64
	docker manifest push --purge $(1):$(CI_COMMIT_BRANCH)

	docker manifest create $(1):$(CI_COMMIT_BRANCH)-ssh $(1):debian-amd64-ssh-$(CI_COMMIT_BRANCH) $(1):debian-arm64-ssh-$(CI_COMMIT_BRANCH)
	docker manifest annotate $(1):$(CI_COMMIT_BRANCH)-ssh $(1):debian-arm64-ssh-$(CI_COMMIT_BRANCH) --os linux --arch arm64
	docker manifest push --purge $(1):$(CI_COMMIT_BRANCH)-ssh
endef

push-manifest: login login-gitlab
	$(call push_manifests,$(IMAGE_NAME))
	$(call push_manifests,$(GITLAB_IMAGE_NAME))
